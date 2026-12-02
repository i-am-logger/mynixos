# Linux implementation of claude-code's fleetWake (./options-linux.nix).
#
# fleetd's watch.sh blocks reading ~/.claude/fleet/events.fifo and rescans
# new/ on any line, and checks `systemctl --user is-active fleet-new.path`,
# so the unit names are part of that contract. These were transient units
# once, and went with the session that made them.
#
# A write to a FIFO blocks until a reader opens it. watch.sh holds it open
# read-write while it runs; when it does not run, `timeout` ends the write
# rather than leaving the service hanging. Mail is still in new/ for its next
# scan, so the lost wake costs nothing.
#
# accounts (decision 0251): each account's folder is ~/.claude/accounts/<name>, inside the
# persisted ~/.claude, so it needs no persistence or mount of its own. A boot-time unit moves the
# old ~/.claude-<name> folders there once, and archives retired ones (never deletes).
args@{ config, lib, pkgs, utils, ... }:

let
  persistPath = config.my.storage.impermanence.persistPath;
  impermanent = config.my.storage.impermanence.enable;
  app = (import ../../../../../lib/mk-app.nix).mkApp args {
    path = "ai.tools.claude-code";
    home = { cfg, pkgs, lib, ... }: lib.mkMerge [
      (lib.mkIf cfg.fleetWake.enable {
        systemd.user.paths.fleet-new = {
          Unit.Description = "Wake fleetd on new fleet mail";
          Path.PathChanged = "%h/.claude/fleet/new";
          Install.WantedBy = [ "default.target" ];
        };
        systemd.user.services.fleet-new = {
          Unit.Description = "Tell fleetd's watch.sh that fleet mail arrived";
          Service = {
            Type = "oneshot";
            ExecStart = "${pkgs.coreutils}/bin/timeout 2 ${pkgs.runtimeShell} -c 'echo new > %h/.claude/fleet/events.fifo'";
          };
        };
      })
    ];
  };
in
app // {
  config = lib.mkMerge [
    app.config
    # Accounts from a private file, keyed account@domain (AC8).
    (import ./accounts-file.nix { inherit config lib pkgs; })
    # The move (0251): once, at boot, on the folders' real home (the persist root on
    # impermanence), each old ~/.claude-<name> becomes ~/.claude/accounts/<name>, and each retired
    # one goes to ~/.claude/archive/accounts/<date>/<name>. Never a delete. If an account has both
    # an old and a new folder, the unit fails and touches nothing. The same unit options as the
    # binds' prep (0248): among the local mounts, before local-fs.target.
    (
      let
        moveUsers = lib.filterAttrs
          (_: u: u.apps.ai.tools.claude-code.enable
          && (u.apps.ai.tools.claude-code.accounts != [ ] || u.apps.ai.tools.claude-code.retiredAccounts != [ ]))
          (import ../../../../../lib/active-users.nix lib config.my.users);
      in
      {
        systemd.services = lib.mkMerge (lib.mapAttrsToList
          (name: userCfg:
            let
              cfg = userCfg.apps.ai.tools.claude-code;
              home = config.users.users.${name}.home;
              inherit (config.users.users.${name}) group;
              root = if impermanent then "${persistPath}${home}" else home;
              q = lib.escapeShellArg;
            in
            {
              "claude-accounts-move-${name}" = {
                description = "${name}'s Claude account folders under ~/.claude/accounts (decision 0251)";
                unitConfig = {
                  DefaultDependencies = false;
                  RequiresMountsFor = [ root ];
                };
                after = [ "local-fs-pre.target" ];
                before = [ "claude-projects-mountpoints-${name}.service" "local-fs.target" "umount.target" ];
                conflicts = [ "umount.target" ];
                wantedBy = [ "local-fs.target" ];
                serviceConfig = { Type = "oneshot"; RemainAfterExit = true; };
                path = [ pkgs.coreutils ];
                script = ''
                  r=${q root}
                  conflict=0
                  for a in ${lib.escapeShellArgs cfg.accounts}; do
                    if [ -e "$r/.claude-$a" ] && [ -e "$r/.claude/accounts/$a" ]; then
                      echo "claude-accounts-move: both $r/.claude-$a and $r/.claude/accounts/$a exist; neither is touched" >&2
                      conflict=1
                    fi
                  done
                  [ "$conflict" = 0 ] || exit 1
                  install -d -o ${name} -g ${group} "$r/.claude" "$r/.claude/accounts"
                  for a in ${lib.escapeShellArgs cfg.accounts}; do
                    if [ -d "$r/.claude-$a" ] && [ ! -L "$r/.claude-$a" ]; then
                      mv "$r/.claude-$a" "$r/.claude/accounts/$a"
                      echo "claude-accounts-move: $r/.claude-$a -> $r/.claude/accounts/$a"
                    fi
                  done
                  archive="$r/.claude/archive/accounts/$(date -u +%F)"
                  for a in ${lib.escapeShellArgs cfg.retiredAccounts}; do
                    if [ -d "$r/.claude-$a" ] && [ ! -L "$r/.claude-$a" ]; then
                      install -d -o ${name} -g ${group} "$r/.claude/archive" "$r/.claude/archive/accounts" "$archive"
                      if [ -e "$archive/$a" ]; then
                        echo "claude-accounts-move: $archive/$a exists; $r/.claude-$a is left in place" >&2
                        exit 1
                      fi
                      mv "$r/.claude-$a" "$archive/$a"
                      echo "claude-accounts-move: retired $r/.claude-$a -> $archive/$a"
                    fi
                  done
                '';
              };
            })
          moveUsers);
      }
    )

    # accountProjects = "bind-mount" (BM2, decision 0209's shape): each
    # ~/.claude/accounts/<name>/projects is a bind of ~/.claude/projects. A oneshot
    # first turns a symlink an earlier switch left into a directory (a mount
    # point can't be a symlink); the claudeAccounts step then leaves the
    # mounted directory alone, and home-manager waits for the binds.
    (
      let
        bindUsers = lib.filterAttrs
          (_: u: u.apps.ai.tools.claude-code.enable
          && u.apps.ai.tools.claude-code.accountProjects == "bind-mount"
          && u.apps.ai.tools.claude-code.accounts != [ ])
          (import ../../../../../lib/active-users.nix lib config.my.users);
        per = name: userCfg: rec {
          home = config.users.users.${name}.home;
          inherit (config.users.users.${name}) group;
          src = "${home}/.claude/projects";
          dir = a: "${home}/.claude/accounts/${a}/projects";
          prep = "claude-projects-mountpoints-${name}";
          inherit (userCfg.apps.ai.tools.claude-code) accounts;
        };
      in
      {
        # Static top-level keys: which options this defines can't depend on
        # config.my.users, or reading my.users would recurse.
        systemd.services = lib.mkMerge (lib.mapAttrsToList
          (name: userCfg: with per name userCfg; {
            ${prep} = {
              description = "${name}'s Claude account projects folders as directories for their bind mounts";
              # No default dependencies: the binds are local mounts, so they come before
              # local-fs.target, and a prep unit with its defaults (after basic.target) made a
              # cycle that systemd broke by dropping jobs, home-manager's among them (ads-dev1's
              # gen 49). It runs among the local mounts instead, after the persisted folders.
              unitConfig = {
                DefaultDependencies = false;
                RequiresMountsFor = [ "${home}/.claude" ];
              };
              after = [ "local-fs-pre.target" "claude-accounts-move-${name}.service" ];
              before = map (a: "${utils.escapeSystemdPath (dir a)}.mount") accounts ++ [ "local-fs.target" "umount.target" ];
              conflicts = [ "umount.target" ];
              serviceConfig = { Type = "oneshot"; RemainAfterExit = true; };
              path = [ pkgs.coreutils ];
              script = ''
                install -d -o ${name} -g ${group} ${lib.escapeShellArg src} ${lib.escapeShellArg "${home}/.claude/accounts"}
              '' + lib.concatMapStrings
                (a: ''
                  p=${lib.escapeShellArg (dir a)}
                  if [ -L "$p" ]; then rm -f "$p"; fi
                  install -d -o ${name} -g ${group} "$(dirname "$p")" "$p"
                '')
                accounts;
            };
            "home-manager-${name}".unitConfig.RequiresMountsFor = map dir accounts;

            # After boot: every account's projects bind is there (BR1c). A missing one fails this
            # unit with an ALERT line naming it, so head's boot guard and a reader of the journal
            # see it; it pulls no mount in itself (After, not Wants).
            "claude-projects-binds-check-${name}" = {
              description = "${name}'s Claude account projects binds are all mounted";
              after = map (a: "${utils.escapeSystemdPath (dir a)}.mount") accounts ++ [ "home-manager-${name}.service" ];
              wantedBy = [ "multi-user.target" ];
              serviceConfig = { Type = "oneshot"; RemainAfterExit = true; };
              path = [ pkgs.util-linux ];
              script = ''
                missing=0
              '' + lib.concatMapStrings
                (a: ''
                  if ! mountpoint -q ${lib.escapeShellArg (dir a)}; then
                    echo "ALERT claude-projects-binds-check: ${a}'s projects bind is missing at ${dir a}"
                    missing=1
                  fi
                '')
                accounts + ''
                exit "$missing"
              '';
            };
          })
          bindUsers);
        systemd.mounts = lib.concatLists (lib.mapAttrsToList
          (name: userCfg: with per name userCfg; map
            (a: {
              what = src;
              where = dir a;
              type = "none";
              options = "bind";
              requires = [ "${prep}.service" ];
              after = [ "${prep}.service" ];
              unitConfig.RequiresMountsFor = [ "${home}/.claude" ];
              wantedBy = [ "local-fs.target" ];
            })
            accounts)
          bindUsers);
      }
    )
  ];
}
