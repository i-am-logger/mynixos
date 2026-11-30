# Linux implementation of the per-user radicle node declared in ./default.nix.
#
# Three units, all gated on the user's `apps.dev.tools.radicle.node.enable` and
# all dormant until `rad auth` has created ~/.radicle/keys (rad auth owns key
# creation and refuses to adopt a pre-existing config.json, so declarative
# config must follow it, not precede it):
#
# 1. radicle-config-pin -- copies the store-rendered private-net config.json
#    over ~/.radicle/config.json on login. `rad auth` writes the PUBLIC
#    bootstrap seeds into preferredSeeds; this pin is what keeps a user
#    profile inside the private net. A copy, not a symlink: `rad config`
#    subcommands expect a writable file. (lib.hm.dag is unavailable through
#    mkApp's home function -- see my/hardware/security-keys/yubico/gpg.nix
#    for the same trade -- so this is a user service, not home.activation.)
#
# 2. radicle-node -- the daemon, outbound-only, run against the store config
#    directly (--config), so it is correct even before the pin has run. The
#    key is the user's own; `rad auth` protects it with a passphrase by
#    default, and a passphrase-protected key cannot start non-interactively,
#    so docs/radicle.md recommends passphrase-less user keys on this fleet
#    (disks are encrypted; the machine key in my.infra.radicle makes the same
#    call).
#
# 3. radicle-node.socket -- the node's control socket, bound by systemd rather
#    than by the node. ~/.radicle persists across boots, so a socket file left
#    by a node that died uncleanly survives the reboot, and the node refuses to
#    start while bind() finds its path taken ("another node appears to be
#    running"). systemd replaces a stale socket file when it binds; the node
#    takes the listener over as the fd named "control" (radicle-node's
#    `systemd` feature, on by default) and never binds the path itself.
args:

(import ../../../../../lib/mk-app.nix).mkApp args {
  path = "dev.tools.radicle";
  home = { cfg, name, pkgs, lib, config, ... }:
    let
      # One alias everywhere, the store config's and a generated key's: <user>@<hostname>.
      alias = if cfg.node.alias != null then cfg.node.alias else "${name}@${config.networking.hostName}";
      nodeConfig = builtins.toJSON {
        preferredSeeds = [ ];
        node = {
          inherit alias;
          listen = [ ];
          peers.type = "static";
          inherit (cfg.node) connect;
        } // lib.optionalAttrs (cfg.node.proxy != null) {
          inherit (cfg.node) proxy;
          externalAddresses = [ ];
          network = "main";
          seedingPolicy.default = "block";
        };
      };
      configFile = pkgs.writeText "radicle-user-config.json" nodeConfig;
      rad = "${pkgs.radicle-node}/bin/rad";
      env = [ "RAD_HOME=%h/.radicle" "PATH=${lib.makeBinPath [ pkgs.radicle-node pkgs.git pkgs.coreutils ]}" ];
      # RD8: the policies (`rad seed --no-fetch`, `rad follow`), each idempotent; then each seeded
      # repository is fetched, and the unit fails until it is in storage, so restart-on-failure
      # retries until the seed answers (at boot it often isn't reachable yet).
      policies = pkgs.writeShellScript "radicle-policies" (lib.concatStringsSep "\n" (
        [ "set -eu" ]
        ++ map (s: "${rad} seed ${lib.escapeShellArg s.rid} --scope ${s.scope} --no-fetch") cfg.node.seed
        ++ lib.mapAttrsToList (alias: nid: "${rad} follow ${lib.escapeShellArg nid} --alias ${lib.escapeShellArg alias}") cfg.node.follow
        ++ map (s: "${rad} sync ${lib.escapeShellArg s.rid} --fetch || true") cfg.node.seed
        ++ map (s: "test -d \"$RAD_HOME/storage/${lib.removePrefix "rad:" s.rid}\" || { echo 'radicle-policies: ${s.rid} is not fetched yet' >&2; exit 1; }") cfg.node.seed
      ));
      identity = pkgs.writeShellScript "radicle-identity" ''
        set -eu
        RAD_PASSPHRASE= ${rad} auth --alias ${lib.escapeShellArg alias}
      '';
    in
    lib.mkIf cfg.node.enable {
      systemd.user = {
        services = {
          radicle-config-pin = {
            Unit = {
              Description = "Pin ~/.radicle/config.json to the private-net shape";
              ConditionPathExists = "%h/.radicle/keys/radicle.pub";
            };
            Service = {
              Type = "oneshot";
              ExecStart = "${pkgs.coreutils}/bin/install -m 600 ${configFile} %h/.radicle/config.json";
            };
            Install.WantedBy = [ "default.target" ];
          };

          radicle-node = {
            Unit = {
              Description = "Radicle node (user, outbound-only)";
              After = [ "radicle-config-pin.service" "radicle-node.socket" ];
              Wants = [ "radicle-config-pin.service" ];
              Requires = [ "radicle-node.socket" ];
              ConditionPathExists = "%h/.radicle/keys/radicle";
            };
            Service = {
              ExecStart = "${pkgs.radicle-node}/bin/radicle-node --config ${configFile}";
              Restart = "on-failure";
              RestartSec = "30";
              Environment = [ "RAD_HOME=%h/.radicle" ];
            };
            Install.WantedBy = [ "default.target" ];
          };

          radicle-identity = lib.mkIf cfg.node.identity.generate {
            Unit = {
              Description = "Make this node's Radicle key if there is none";
              ConditionPathExists = "!%h/.radicle/keys/radicle";
              Before = [ "radicle-config-pin.service" "radicle-node.service" ];
            };
            Service = {
              Type = "oneshot";
              Environment = env;
              ExecStart = "${identity}";
              # The node's units were condition-skipped for want of a key; start them now it exists.
              ExecStartPost = "${pkgs.systemd}/bin/systemctl --user --no-block start radicle-config-pin.service radicle-node.socket radicle-node.service"
                + lib.optionalString (cfg.node.seed != [ ] || cfg.node.follow != { }) " radicle-policies.service";
            };
            Install.WantedBy = [ "default.target" ];
          };

          radicle-policies = lib.mkIf (cfg.node.seed != [ ] || cfg.node.follow != { }) {
            Unit = {
              Description = "Radicle seed and follow policies (rad seed, rad follow)";
              After = [ "radicle-node.service" ];
              Wants = [ "radicle-node.service" ];
              ConditionPathExists = "%h/.radicle/keys/radicle";
            };
            Service = {
              Type = "oneshot";
              RemainAfterExit = true;
              Environment = env;
              ExecStart = "${policies}";
              Restart = "on-failure";
              RestartSec = "30";
            };
            Install.WantedBy = [ "default.target" ];
          };
        };

        sockets.radicle-node = {
          Unit = {
            Description = "Radicle node control socket";
            # The node's own condition: a socket for a node that cannot start
            # would activate it on every `rad` connection until systemd's trigger
            # rate limit failed the socket.
            ConditionPathExists = "%h/.radicle/keys/radicle";
          };
          Socket = {
            ListenStream = "%h/.radicle/node/control.sock";
            FileDescriptorName = "control";
            SocketMode = "0600";
          };
          Install.WantedBy = [ "sockets.target" ];
        };
      };
    };
}
