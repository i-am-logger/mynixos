# headscale-enroll (RD8, .build/myoslabs-architect/rd7/connected-by-update.md section 3): a host on the
# Tailscale tailnet sends its side instance's registration ID; enroll checks the caller with tailscaled's
# WhoIs, against the Nix list allowedHosts, and registers it under `user`. No pre-auth key exists or
# moves. Socket-activated, one process per connection; the port is open on tailscale0 only, and a caller
# that isn't a Tailscale node has no WhoIs.
{ config, lib, pkgs, ... }:

let
  cfg = config.my.network.headscale;
  e = cfg.enroll;
  allowed = lib.concatStringsSep " " e.allowedHosts;
  handler = pkgs.writeShellScript "headscale-enroll" ''
    set -u
    PATH=${lib.makeBinPath [ pkgs.coreutils pkgs.jq pkgs.tailscale config.services.headscale.package ]}
    peer=''${REMOTE_ADDR:-}
    read -r id || { echo "denied: no registration id"; exit 1; }
    case "$id" in *[!A-Za-z0-9_-]*|"") echo "denied: bad registration id"; exit 1 ;; esac
    name=$(tailscale whois --json "$peer" 2>/dev/null | jq -r '.Node.ComputedName // .Node.Name // empty' | cut -d. -f1)
    case " ${allowed} " in
      *" $name "*) ;;
      *) echo "denied: $peer (\"$name\") is not an allowed host" >&2; echo "denied"; exit 1 ;;
    esac
    if headscale auth register --auth-id "$id" --user ${lib.escapeShellArg e.user} >&2; then
      echo "enrolled: $name ($peer)" >&2; echo "ok"
    else
      echo "failed"; exit 1
    fi
  '';
in
{
  config = lib.mkIf (cfg.enable && e.enable) {
    # headscale and enroll are reached over the Tailscale tailnet only.
    networking.firewall.interfaces.tailscale0.allowedTCPPorts = [ cfg.port e.port ];
    systemd = {
      # headscale binds the tailnet address, which exists once tailscaled is up; nixpkgs' unit
      # restarts it until then.
      services = {
        headscale.after = [ "tailscaled.service" ];
        "headscale-enroll@" = {
          description = "headscale-enroll: one registration";
          after = [ "headscale.service" ];
          serviceConfig = {
            ExecStart = "${handler}";
            StandardInput = "socket";
            StandardOutput = "socket";
            StandardError = "journal";
          };
        };
      };
      sockets.headscale-enroll = {
        description = "headscale-enroll: register side instances by their Tailscale identity";
        wantedBy = [ "sockets.target" ];
        socketConfig = {
          ListenStream = e.port;
          Accept = true;
        };
      };
    };
  };
}
