# my.network.tailnet.side (RD4, RD8): our headscale's tailnet, beside Tailscale. A second tailscaled in
# userspace networking (its own state, socket, port and SOCKS5 proxy), so it adds no interface, no 52xx
# rules, no table-52 routes and no DNS (RD4's VM proof). tailnet-side-join enrols it once: if it isn't
# logged in, `tailscale up` prints a registration ID, which goes to headscale-enroll over the Tailscale
# tailnet. Already logged in, it does nothing. It is never an exit node and advertises no routes.
{ config, lib, pkgs, ... }:

let
  cfg = config.my.network.tailnet.side;
  sock = "/run/tailscale-side/tailscaled.sock";
  join = pkgs.writeShellScript "tailnet-side-join" ''
    set -eu
    PATH=${lib.makeBinPath [ pkgs.coreutils pkgs.gnugrep pkgs.jq pkgs.tailscale pkgs.netcat-openbsd ]}
    S=--socket=${sock}
    for _ in $(seq 60); do [ -S ${sock} ] && break; sleep 1; done
    if [ "$(tailscale $S status --json 2>/dev/null | jq -r .BackendState)" = Running ]; then exit 0; fi
    # enroll is reached over the Tailscale tailnet, so that comes first.
    tailscale status --json | jq -e '.BackendState == "Running"' >/dev/null
    out=$(mktemp)
    tailscale $S up --login-server ${lib.escapeShellArg cfg.loginServer} --hostname ${lib.escapeShellArg config.networking.hostName} \
      --accept-dns=false --accept-routes=false --json > "$out" 2>&1 &
    up=$!
    id=
    for _ in $(seq 60); do
      id=$(grep -o '/register/[A-Za-z0-9_-]*' "$out" | head -1 | cut -d/ -f3 || true)
      [ -n "$id" ] && break
      sleep 1
    done
    if [ -z "$id" ]; then cat "$out" >&2; kill "$up" 2>/dev/null || true; exit 1; fi
    reply=$(printf '%s\n' "$id" | nc -N -w 30 ${lib.escapeShellArg cfg.enroll.host} ${toString cfg.enroll.port})
    echo "enroll: $reply"
    [ "$reply" = ok ] || { kill "$up" 2>/dev/null || true; exit 1; }
    wait "$up"
  '';
in
{
  config = lib.mkIf cfg.enable {
    systemd.services.tailscaled-side = {
      description = "tailscaled for our headscale's tailnet (userspace networking)";
      after = [ "network-online.target" ];
      wants = [ "network-online.target" ];
      wantedBy = [ "multi-user.target" ];
      serviceConfig = {
        ExecStart = lib.concatStringsSep " " [
          "${pkgs.tailscale}/bin/tailscaled"
          "--tun=userspace-networking"
          "--state=/var/lib/tailscale-side/tailscaled.state"
          "--socket=${sock}"
          "--port=${toString cfg.port}"
          "--socks5-server=127.0.0.1:${toString cfg.socksPort}"
        ];
        StateDirectory = "tailscale-side";
        RuntimeDirectory = "tailscale-side";
        Restart = "on-failure";
      };
    };

    systemd.services.tailnet-side-join = {
      description = "Enrol the side tailnet once, through headscale-enroll";
      after = [ "tailscaled-side.service" "tailscaled.service" ];
      wants = [ "tailscaled-side.service" ];
      wantedBy = [ "multi-user.target" ];
      serviceConfig = {
        Type = "oneshot";
        RemainAfterExit = true;
        ExecStart = "${join}";
        Restart = "on-failure";
        RestartSec = "30";
      };
    };

    networking.firewall.allowedUDPPorts = [ cfg.port ];
  };
}
