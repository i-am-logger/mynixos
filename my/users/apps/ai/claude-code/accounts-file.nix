# Claude accounts from a private file, keyed account@domain (decisions 0250; AC8; security AC7).
# Folders: ~/.claude/accounts/<domain>/<account>/. Two steps per user:
#  - claude-accounts-prepare-<user>, run AS THE USER: renames the one-time map's bare folders
#    (no-replace, same file system), rewrites their marketplaces' old paths (whole paths, the
#    original archived), makes each active account's folders, and archives retired ones.
#  - claude-accounts-binds-<user>, ROOT, which only mounts: a typed helper binds ~/.claude/projects
#    onto each active account's projects from descriptors (no symbolic link beneath the home),
#    keeping the source mount's nosuid/nodev, and never unmounts. A path unit reruns both when the file changes, so adding an
#    account is live and leaves the existing binds (and their mount ids) alone.
# The file is a string option, never a Nix path, so its addresses never enter the store.
{ config, lib, pkgs }:
let
  users = lib.filterAttrs
    (_: u: u.apps.ai.tools.claude-code.enable && u.apps.ai.tools.claude-code.accountsFile != null)
    (import ../../../../../lib/active-users.nix lib config.my.users);
  helper = pkgs.callPackage ../../../../../packages/claude-account-binds { };
  per = name: u: rec {
    cfg = u.apps.ai.tools.claude-code;
    home = config.users.users.${name}.home;
    inherit (config.users.users.${name}) group;
    prepare = "claude-accounts-prepare-${name}";
    binds = "claude-accounts-binds-${name}";
    check = "claude-accounts-check-${name}";
    helperArgs = ''${lib.escapeShellArg home} ${lib.escapeShellArg cfg.accountsFile} "$(id -u ${lib.escapeShellArg name})"'';
    script = pkgs.writeShellApplication {
      name = prepare;
      runtimeInputs = [ pkgs.coreutils pkgs.gnugrep pkgs.jq pkgs.util-linux ];
      text = ''
        h=${lib.escapeShellArg home}
        file=${lib.escapeShellArg cfg.accountsFile}
        map=${lib.escapeShellArg (if cfg.accountsMapFile == null then "" else cfg.accountsMapFile)}
        acc="$h/.claude/accounts"
        arch="$h/.claude/archive/accounts/$(date -u +%F)"
        alert() { echo "ALERT ${prepare}: $*"; }
        # account@domain: the account has no dot, the domain has one; no "/", "..", or leading dot.
        valid() { [[ $1 =~ ^[a-z0-9][a-z0-9_-]*@[a-z0-9][a-z0-9_-]*(\.[a-z0-9][a-z0-9_-]*)+$ ]]; }
        lines() { if [ -f "$1" ] && [ ! -L "$1" ]; then head -n 64 "$1" | grep -v -E '^[[:space:]]*(#|$)' || true; fi; }
        # Whole-path rewrite of a moved folder's marketplaces (architect, AC8): the original goes to
        # the archive first (no-replace); a file that doesn't parse is left as it is; idempotent.
        rewrite() { # <folder> <old path> <new path> <domain/account>
          local k="$1/plugins/known_marketplaces.json" out
          [ -f "$k" ] && [ ! -L "$k" ] || return 0
          grep -qF -e "$2\"" -e "$2/" "$k" || return 0
          install -d -m 0700 "$arch/$4/plugins"
          cp -n --preserve=mode,timestamps "$k" "$arch/$4/plugins/known_marketplaces.json"
          if out=$(jq --arg o "$2" --arg n "$3" \
              'walk(if type == "string" and (. == $o or startswith($o + "/")) then $n + .[($o | length):] else . end)' "$k"); then
            printf '%s\n' "$out" > "$k.tmp" && chmod --reference="$k" "$k.tmp" && mv -f "$k.tmp" "$k"
            echo "${prepare}: rewrote the old path in $4/plugins/known_marketplaces.json"
          else
            alert "$4/plugins/known_marketplaces.json doesn't parse; left untouched"
          fi
        }
        install -d -m 0700 "$h/.claude" "$acc"
        # The shared projects folder every account's projects binds to.
        if [ ! -L "$h/.claude/projects" ]; then install -d -m 0700 "$h/.claude/projects"; fi
        if [ -n "$map" ]; then
          lines "$map" | while read -r bare id _; do
            if ! [[ $bare =~ ^[a-z0-9][a-z0-9_-]*$ ]] || ! valid "$id"; then alert "a map line is not '<bare-name> account@domain'"; continue; fi
            d=''${id#*@} a=''${id%@*} src="$acc/$bare" dst="$acc/''${id#*@}/''${id%@*}"
            if [ -d "$src" ] && [ ! -L "$src" ]; then
              # A live run (a switch) never renames a folder in use: its mount would go with it,
              # under the running sessions (security AC8 #1). The next boot renames it.
              if mountpoint -q "$src/projects"; then alert "$bare is in use (its projects is mounted); it is renamed at the next boot"; continue; fi
              install -d -m 0700 "$acc/$d"
              if [ -e "$dst" ]; then alert "$id's folder exists; $bare is left in place"; continue; fi
              mv -nT "$src" "$dst" && echo "${prepare}: $bare -> $d/$a"
            fi
            if [ -d "$dst" ] && [ ! -L "$dst" ]; then rewrite "$dst" "$src" "$dst" "$d/$a"; fi
          done
        fi
        # The shared links (AC8l): CLAUDE.md, settings.json and sessions to ~/.claude's, absolute,
        # made only where nothing is. A correct link (its text equals the target) is left alone;
        # anything else in the way stays, named in one ALERT for the account. `shared` moves a real
        # entry to the archive first (no-replace), then links. Never a replace, never a delete.
        links() { # <id> <domain> <account> <option>
          local n f t left=""
          for n in CLAUDE.md settings.json sessions; do
            f="$acc/$2/$3/$n" t="$h/.claude/$n"
            if [ -L "$f" ]; then [ "$(readlink "$f")" = "$t" ] || left="$left $n"; continue; fi
            if [ -e "$f" ] && [ "$4" = shared ]; then
              install -d -m 0700 "$h/.claude/archive" "$h/.claude/archive/accounts" "$arch" "$arch/$2" "$arch/$2/$3"
              if [ ! -e "$arch/$2/$3/$n" ]; then mv -nT "$f" "$arch/$2/$3/$n" || true; fi
            fi
            if [ -e "$f" ] || [ -L "$f" ]; then left="$left $n"; continue; fi
            ln -s "$t" "$f" || left="$left $n"
          done
          if [ -n "$left" ]; then alert "$1: left unlinked, something else is in the way:$left"; fi
        }
        lines "$file" | while read -r id state opt _; do
          if ! valid "$id"; then alert "a line is not a valid account@domain"; continue; fi
          d=''${id#*@} a=''${id%@*}
          case $state in
            active)
              if [ -L "$acc/$d" ] || [ -L "$acc/$d/$a" ] || [ -L "$acc/$d/$a/projects" ]; then alert "$id: a symbolic link in its folder path"; continue; fi
              # One account whose folders can't be made doesn't stop the others (AC8n).
              if ! install -d -m 0700 "$acc/$d" "$acc/$d/$a" "$acc/$d/$a/projects"; then alert "$id: its folders can't be made"; continue; fi
              links "$id" "$d" "$a" "''${opt:-}" ;;
            retired)
              src="$acc/$d/$a"
              [ -d "$src" ] && [ ! -L "$src" ] || continue
              if mountpoint -q "$src/projects"; then alert "$id is still bound; it is archived at the next boot"; continue; fi
              install -d -m 0700 "$h/.claude/archive" "$h/.claude/archive/accounts" "$arch" "$arch/$d"
              if [ -e "$arch/$d/$a" ]; then alert "$arch/$d/$a exists; $id is left in place"; continue; fi
              # Log out of an account before retiring it: its token stays valid in the archive.
              mv -nT "$src" "$arch/$d/$a" && echo "${prepare}: retired $id -> archive" ;;
            *) alert "$id: the state is not active or retired" ;;
          esac
        done
      '';
    };
  };
in
lib.mkIf (users != { }) {
  assertions = lib.concatLists (lib.mapAttrsToList
    (name: u: with per name u; [
      {
        assertion = lib.hasPrefix "${home}/" cfg.accountsFile
          && (cfg.accountsMapFile == null || lib.hasPrefix "${home}/" cfg.accountsMapFile)
          && (cfg.accountLabelsFile == null || lib.hasPrefix "${home}/" cfg.accountLabelsFile);
        message = "my.users.${name}.apps.ai.tools.claude-code: accountsFile and accountsMapFile must be beneath ${home}";
      }
      {
        assertion = cfg.accounts == [ ] && cfg.retiredAccounts == [ ];
        message = "my.users.${name}.apps.ai.tools.claude-code: accountsFile replaces accounts and retiredAccounts; leave them empty";
      }
    ])
    users);

  systemd.services = lib.mkMerge (lib.mapAttrsToList
    (name: u: with per name u; {
      ${prepare} = {
        description = "${name}'s Claude account folders: map, make and retire, as ${name}";
        after = [ "local-fs.target" ];
        # No start limit (AC8m): it's idempotent and add-only, so a rerun per write is harmless,
        # and a limit would only turn an add into a silent skip. A failed run still reports.
        unitConfig = { RequiresMountsFor = [ "${home}/.claude" ]; StartLimitIntervalSec = 0; OnFailure = [ "${check}.service" ]; };
        serviceConfig = { Type = "oneshot"; User = name; Group = group; ExecStart = lib.getExe script; TimeoutStartSec = "60s"; };
      };
      ${binds} = {
        description = "${name}'s Claude account projects binds (root only mounts)";
        requires = [ "${prepare}.service" ];
        after = [ "${prepare}.service" ];
        before = [ "home-manager-${name}.service" ];
        wantedBy = [ "multi-user.target" ];
        # No start limit (AC8m), as prepare. Every run ends in the check, which reports any active
        # account left unbound and reruns this once if the file changed while it ran.
        unitConfig = { StartLimitIntervalSec = 0; OnSuccess = [ "${check}.service" ]; OnFailure = [ "${check}.service" ]; };
        serviceConfig = {
          Type = "oneshot";
          # Nothing it reads can hold it: home-manager waits behind it at boot (security AC8 #2).
          TimeoutStartSec = "30s";
          # Where each run records the hash of what it parsed, for the check.
          RuntimeDirectory = "claude-account-binds";
          RuntimeDirectoryMode = "0700";
          RuntimeDirectoryPreserve = true;
          CapabilityBoundingSet = [ "CAP_SYS_ADMIN" "CAP_DAC_READ_SEARCH" ];
          NoNewPrivileges = true;
          # No network, without a private namespace: PrivateNetwork would give the unit its own
          # mount namespace, and the binds would vanish with it.
          RestrictAddressFamilies = [ "AF_UNIX" ];
          IPAddressDeny = "any";
        };
        path = [ pkgs.coreutils ];
        script = "exec ${lib.getExe helper} ${helperArgs}";
      };
      # The end-to-end check after every run (AC8m): one ALERT per active account that isn't bound,
      # whatever skipped it. Root reads the file only through the helper (security AC8m).
      ${check} = {
        description = "${name}'s Claude accounts: every active one is bound";
        unitConfig.StartLimitIntervalSec = 0;
        serviceConfig = {
          Type = "oneshot";
          TimeoutStartSec = "30s";
          # The same root-only state as binds, made here too: the check can run first, when
          # prepare fails before binds ever has (security AC8 #5, #7).
          RuntimeDirectory = "claude-account-binds";
          RuntimeDirectoryMode = "0700";
          RuntimeDirectoryPreserve = true;
          CapabilityBoundingSet = [ "CAP_DAC_READ_SEARCH" ];
          NoNewPrivileges = true;
          RestrictAddressFamilies = [ "AF_UNIX" ];
          IPAddressDeny = "any";
        };
        path = [ pkgs.coreutils config.systemd.package ];
        script = ''
          rc=0
          ${lib.getExe helper} --check ${helperArgs} ${lib.optionalString (cfg.accountLabelsFile != null) (lib.escapeShellArg cfg.accountLabelsFile)} || rc=$?
          # 3: the file changed while the run parsed it; run once more (that run ends in a check).
          if [ "$rc" = 3 ]; then systemctl start --no-block ${binds}.service; fi
          # A dead watcher sees no further write until it's restarted (security AC8 #6).
          if systemctl is-failed -q claude-accounts-${name}.path; then
            echo "ALERT ${check}: the watcher claude-accounts-${name}.path has failed; the accounts file isn't watched"
          fi
        '';
      };
      "home-manager-${name}" = { wants = [ "${binds}.service" ]; after = [ "${binds}.service" ]; };
    })
    users);

  systemd.paths = lib.mkMerge (lib.mapAttrsToList
    (name: u: with per name u; {
      "claude-accounts-${name}" = {
        description = "Rebind ${name}'s Claude accounts when the accounts file changes";
        wantedBy = [ "paths.target" ];
        # A trigger limit stays (any session can fire it), set well above a burst of real adds;
        # tripping it fails the watcher, and the check then reports (AC8m).
        unitConfig.OnFailure = [ "${check}.service" ];
        pathConfig = { PathChanged = cfg.accountsFile; Unit = "${binds}.service"; TriggerLimitIntervalSec = "10s"; TriggerLimitBurst = 200; };
      };
    })
    users);
}
