# The per-user radicle NODE option -- declared here, not in ./default.nix, so
# it exists on Linux ALONE.
#
# Reach is structural (CLAUDE.md): the implementation in ./linux.nix is a
# home-manager `systemd.user.services` pair, which nix-darwin does not provide.
# Declared cross-platform it would be settable-and-inert on the Mac -- exactly
# the silent no-op the invariant exists to prevent. The CLI itself IS
# cross-platform and stays in ./default.nix.
#
# Shaped like mkApp's own option module: a `my.users` submodule declaration,
# which MERGES with the one ./default.nix produces, adding `node` beneath the
# app option rather than redeclaring it.
{ lib, ... }:

{
  options.my.users = lib.mkOption {
    type = lib.types.attrsOf
      (lib.types.submodule {
        options.apps.dev.tools.radicle = {
          node = lib.mkOption {
            default = { };
            description = "This user's radicle node daemon (implemented on Linux only).";
            type = lib.types.submodule {
              options = {
                enable = lib.mkOption {
                  type = lib.types.bool;
                  default = false;
                  description = ''
                    Run radicle-node as a systemd user service (Linux). Outbound
                    only: it listens nowhere and dials `connect`. Dormant until
                    `rad auth` has created ~/.radicle/keys. This option does not
                    exist on darwin -- run `rad node start` there instead.
                  '';
                };
                connect = lib.mkOption {
                  type = lib.types.listOf lib.types.str;
                  default = [ ];
                  example = [ "z6Mkgv…@yoga.tailnet.ts.net:8776" ];
                  description = "Static peers, <nid>@<host>:<port> (normally just the seed).";
                };
                alias = lib.mkOption {
                  type = lib.types.nullOr lib.types.str;
                  default = null;
                  description = "Node alias in gossip, and a generated key's; defaults to <user>@<hostname>.";
                };
                proxy = lib.mkOption {
                  type = lib.types.nullOr (lib.types.strMatching "[0-9.]+:[0-9]+");
                  default = null;
                  example = "127.0.0.1:1055";
                  description = ''
                    A SOCKS5 proxy every outbound connection goes through (radicle's global `proxy`), such
                    as the side tailnet's (my.network.tailnet.side). It's global, so the node reaches its
                    `connect` peers over that one network.
                  '';
                };
                seed = lib.mkOption {
                  type = lib.types.listOf (lib.types.submodule {
                    options = {
                      rid = lib.mkOption {
                        type = lib.types.strMatching "rad:z[1-9A-HJ-NP-Za-km-z]+";
                        description = "The repository's ID.";
                      };
                      scope = lib.mkOption {
                        type = lib.types.enum [ "all" "followed" ];
                        default = "all";
                        description = "Whose refs to replicate: everyone's, or only followed peers'.";
                      };
                    };
                  });
                  default = [ ];
                  description = ''
                    Repositories this node seeds: radicle-policies sets the policy (`rad seed --no-fetch`),
                    and radicle-fetch-events fetches each one not in storage when a peer connects or
                    announces it. Idempotent; it removes nothing it didn't add. After a seed restarts,
                    the hosts reconnect on radicle's own backoff, so syncing waits that long.
                  '';
                };
                follow = lib.mkOption {
                  type = lib.types.attrsOf (lib.types.strMatching "z6Mk[1-9A-HJ-NP-Za-km-z]+");
                  default = { };
                  example = { ads-dev1 = "z6Mk…"; };
                  description = "Peers this node follows, alias to NID (`rad follow`). NIDs are public keys.";
                };
                identity.generate = lib.mkOption {
                  type = lib.types.bool;
                  default = false;
                  description = ''
                    Make this node's key at activation if there is none, with no passphrase
                    (docs/radicle.md) and the alias <user>@<hostname>. An existing key is never
                    overwritten. A Radicle node key is the host's identity, like an ssh host key.
                  '';
                };
              };
            };
          };
        };
      });
  };
}
