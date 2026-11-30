{ config
, lib
, pkgs
, ...
}:

with lib;

let
  cfg = config.my.network.headscale;
  # The users created at start: the listed ones, and enroll's (RD8).
  users = lib.unique (cfg.users ++ lib.optional cfg.enroll.enable cfg.enroll.user);
  torCfg = config.my.network.tor;

  onionHostnameFile = "/var/lib/tor/onion/headscale/hostname";

  # Minimal local DERP map — satisfies headscale's requirement for at least one entry
  # Nodes will use direct WireGuard connections; DERP relay is localhost-only (unreachable externally)
  localDerpMap = pkgs.writeText "headscale-derp-map.yaml" ''
    regions:
      999:
        regionid: 999
        regioncode: local
        regionname: Local
        nodes:
          - name: local
            regionid: 999
            hostname: 127.0.0.1
            stunport: -1
            derpport: 0
            stunonly: false
  '';

  aclPolicy = pkgs.writeTextFile {
    name = "headscale-acl-policy.json";
    text = builtins.toJSON ({
      inherit (cfg.acl) groups;
      acls = cfg.acl.rules;
    } // lib.optionalAttrs (cfg.acl.tagOwners != { }) {
      inherit (cfg.acl) tagOwners;
    });
  };
in
{
  # RD8: enrolment through the Tailscale identity, beside the server.
  imports = [ ./enroll.nix ];

  config = mkIf cfg.enable {
    services.headscale = {
      enable = true;
      # RD8j: listen on every address, whatever `address` is: yoga's Tailscale IP doesn't exist at
      # boot, so binding it fails. The port is open on tailscale0 only; server_url keeps `address`.
      address = "[::]";
      inherit (cfg) port;
      settings = {
        server_url =
          if cfg.serverUrl != "" then cfg.serverUrl else "http://${cfg.address}:${toString cfg.port}";
        dns = {
          magic_dns = true;
          base_domain = cfg.baseDomain;
          nameservers.global = cfg.nameservers;
        };
        policy.path = toString aclPolicy;
        database = {
          type = "sqlite";
          sqlite.path = "/var/lib/headscale/db.sqlite";
        };
        # Local-only DERP map — no public relays, no metadata leaks
        # Direct WireGuard connections via NAT hole-punching; DERP is a dummy localhost entry
        derp = {
          urls = [ ];
          paths = [ (toString localDerpMap) ];
          auto_update_enabled = false;
        };
        noise.private_key_path = "/var/lib/headscale/noise_private.key";
        prefixes = { inherit (cfg.prefixes) v4 v6; };
      };
    };

    systemd.services = {
      # Override server_url at runtime from tor .onion hostname
      headscale-onion-env = mkIf torCfg.onionServices.headscale.enable {
        description = "Generate Headscale env from Tor onion hostname";
        wantedBy = [ "headscale.service" ];
        before = [ "headscale.service" ];
        after = [ "tor.service" ];
        wants = [ "tor.service" ];

        serviceConfig = {
          Type = "oneshot";
          RemainAfterExit = true;
          RuntimeDirectory = "headscale";
          RuntimeDirectoryMode = "0750";
          User = "root";
          Group = config.services.headscale.group;
        };

        script = ''
          # Wait for tor to generate the .onion hostname
          for i in $(seq 1 60); do
            [ -f ${onionHostnameFile} ] && break
            sleep 1
          done
          if [ ! -f ${onionHostnameFile} ]; then
            echo "ERROR: Tor hostname file not found after 60s: ${onionHostnameFile}" >&2
            exit 1
          fi
          ONION=$(tr -d '[:space:]' < ${onionHostnameFile})
          echo "HEADSCALE_SERVER_URL=http://$ONION:${toString cfg.port}" > /run/headscale/env
          chown ${config.services.headscale.user}:${config.services.headscale.group} /run/headscale/env
          chmod 640 /run/headscale/env
        '';
      };

      headscale = mkIf torCfg.onionServices.headscale.enable {
        after = [ "headscale-onion-env.service" ];
        wants = [ "headscale-onion-env.service" ];
        serviceConfig.EnvironmentFile = [ "-/run/headscale/env" ];
      };

      # Create headscale users after the service starts
      headscale-create-users = mkIf (users != [ ]) {
        description = "Create Headscale users";
        wantedBy = [ "multi-user.target" ];
        after = [ "headscale.service" ];
        wants = [ "headscale.service" ];

        serviceConfig = {
          Type = "oneshot";
          RemainAfterExit = true;
          User = config.services.headscale.user;
          Group = config.services.headscale.group;
        };

        script =
          let
            headscale = "${config.services.headscale.package}/bin/headscale";
          in
          ''
            # Wait for headscale's socket, bounded; never end failed (RD8j).
            up=
            for i in $(seq 1 120); do
              if ${headscale} users list >/dev/null 2>&1; then up=1; break; fi
              sleep 1
            done
            if [ -z "$up" ]; then
              echo "headscale-create-users: headscale not answering after 120 s; users not created" >&2
              exit 0
            fi
          ''
          + concatStringsSep "\n" (
            map
              (user: ''
                ${headscale} users list -o json 2>/dev/null | ${pkgs.jq}/bin/jq -e '.[] | select(.name == "${user}")' >/dev/null 2>&1 || \
                  ${headscale} users create ${escapeShellArg user} || echo "headscale-create-users: ${user} not created" >&2
              '')
              users
          );
      };
    };

    # Reached over the Tailscale tailnet only, never the LAN (RD8j).
    networking.firewall.interfaces.tailscale0.allowedTCPPorts = mkIf (cfg.address != "127.0.0.1") [ cfg.port ];

    # Persist headscale state
    my.system.persistence.features.systemDirectories = [
      "/var/lib/headscale"
    ];
  };
}
