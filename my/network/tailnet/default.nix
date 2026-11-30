# my.network.tailnet.side (RD4, RD8): our headscale's tailnet, beside Tailscale. A second tailscaled in
# userspace networking (its own state, socket, port and SOCKS5 proxy), so it adds no interface, no 52xx
# rules, no table-52 routes and no DNS (RD4's VM proof). tailnet-side-join enrols it once: if it isn't
# logged in, `tailscale up` prints a registration ID, which goes to headscale-enroll over the Tailscale
# tailnet. Already logged in, it does nothing. It is never an exit node and advertises no routes.
{ config, lib, pkgs, ... }:

let
  cfg = config.my.network.tailnet.side;
  sock = "/run/tailscale-side/tailscaled.sock";
  # One attempt; 0 once the side instance is logged in, 1 to try again later.
  attempt = pkgs.writeShellScript "tailnet-side-join-attempt" ''
    set -u
    PATH=${lib.makeBinPath [ pkgs.coreutils pkgs.gnugrep pkgs.jq pkgs.tailscale pkgs.netcat-openbsd ]}
    S=--socket=${sock}
    [ -S ${sock} ] || exit 1
    if [ "$(tailscale $S status --json 2>/dev/null | jq -r .BackendState)" = Running ]; then exit 0; fi
    # enroll is reached over the Tailscale tailnet, so that comes first.
    tailscale status --json 2>/dev/null | jq -e '.BackendState == "Running"' >/dev/null || exit 1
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
    if [ -z "$id" ]; then kill "$up" 2>/dev/null; exit 1; fi
    reply=$(printf '%s\n' "$id" | nc -N -w 30 ${lib.escapeShellArg cfg.enroll.host} ${toString cfg.enroll.port} || true)
    echo "enroll: ''${reply:-no answer}"
    if [ "$reply" != ok ]; then kill "$up" 2>/dev/null; exit 1; fi
    wait "$up"
  '';
  # RD8f: never ends failed. headscale (or the Tailscale tailnet it is reached over) may answer
  # late, and a live switch must not report a failed unit for that: it waits and retries.
  join = pkgs.writeShellScript "tailnet-side-join" ''
    until ${attempt}; do sleep 15; done
    echo "tailnet-side-join: joined"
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
          # No log upload to Tailscale's servers from our own tailnet's daemon (architect, RD8f).
          "--no-logs-no-support"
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
      # simple, not oneshot: starting it returns at once, so a switch never waits on it.
      serviceConfig = {
        Type = "simple";
        ExecStart = "${join}";
      };
    };

    networking.firewall.allowedUDPPorts = [ cfg.port ];
  };
}
