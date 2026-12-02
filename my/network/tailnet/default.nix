# my.network.tailnet.side (RD4, RD8): our headscale's tailnet, beside Tailscale. A second tailscaled in
# userspace networking (its own state, socket, port and SOCKS5 proxy), so it adds no interface, no 52xx
# rules, no table-52 routes and no DNS (RD4's VM proof). tailnet-side-join enrols it once: if it isn't
# logged in, `tailscale up` prints a registration ID, which goes to headscale-enroll over the Tailscale
# tailnet. Already logged in, it does nothing. It is never an exit node and advertises no routes.
{ config, lib, pkgs, ... }:

let
  cfg = config.my.network.tailnet.side;
  sock = "/run/tailscale-side/tailscaled.sock";
  # The login server's host and port, for bash's /dev/tcp.
  hostPath = lib.removePrefix "https://" (lib.removePrefix "http://" cfg.loginServer);
  hostPort = lib.splitString ":" (lib.head (lib.splitString "/" hostPath));
  loginHost = lib.head hostPort;
  loginPort =
    if lib.length hostPort > 1 then lib.last hostPort
    else if lib.hasPrefix "https://" cfg.loginServer then "443" else "80";
  # SJ1 (.build/myoslabs-architect/side-join/join-retry-churn.md): one attempt per start, and systemd
  # retries with backoff. While the server is away an attempt starts no process: the reachability
  # test is bash's own /dev/tcp, and it comes first. No wait loop and no temp file: `tailscale up`
  # is read through a pipe, under one timeout.
  join = pkgs.writeShellScript "tailnet-side-join" ''
    set -u
    PATH=${lib.makeBinPath [ pkgs.coreutils pkgs.jq pkgs.tailscale pkgs.netcat-openbsd ]}
    S=--socket=${sock}
    [ -S ${sock} ] || { echo "tailnet-side-join: tailscaled-side is not up yet"; exit 1; }
    if ! { exec 3<>/dev/tcp/${loginHost}/${loginPort}; } 2>/dev/null; then
      echo "tailnet-side-join: ${loginHost}:${loginPort} is not answering"
      exit 1
    fi
    exec 3>&-
    if [ "$(tailscale $S status --json 2>/dev/null | jq -r .BackendState)" = Running ]; then
      echo "tailnet-side-join: joined"
      exit 0
    fi
    # enroll is reached over the Tailscale tailnet, so that comes first.
    tailscale status --json 2>/dev/null | jq -e '.BackendState == "Running"' >/dev/null \
      || { echo "tailnet-side-join: the Tailscale tailnet is not up yet"; exit 1; }
    coproc UP { timeout 60 tailscale $S up --login-server ${lib.escapeShellArg cfg.loginServer} \
      --hostname ${lib.escapeShellArg config.networking.hostName} --accept-dns=false --accept-routes=false --json 2>&1; }
    fd=''${UP[0]}
    pid=$UP_PID
    id=
    while IFS= read -r -u "$fd" line; do
      case "$line" in
        */register/*) id=''${line##*/register/}; id=''${id%%[!A-Za-z0-9_-]*}; break ;;
      esac
    done
    giveup() {
      echo "tailnet-side-join: $1"
      kill "$pid" 2>/dev/null
      # Don't leave tailscaled-side retrying the control key by itself until the next attempt.
      tailscale $S down 2>/dev/null
      exit 1
    }
    [ -n "$id" ] || giveup "no registration ID"
    reply=$(printf '%s\n' "$id" | nc -N -w 30 ${lib.escapeShellArg cfg.enroll.host} ${toString cfg.enroll.port} || true)
    echo "enroll: ''${reply:-no answer}"
    [ "$reply" = ok ] || giveup "enroll said ''${reply:-nothing}"
    wait "$pid"
    [ "$(tailscale $S status --json 2>/dev/null | jq -r .BackendState)" = Running ] || exit 1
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
      # simple, not oneshot: starting it returns at once, so a switch never waits on it. A failed
      # attempt is retried by systemd, 15 s apart growing to 15 minutes; with no start limit the unit
      # waits in auto-restart and never ends failed (SJ1).
      unitConfig.StartLimitIntervalSec = 0;
      serviceConfig = {
        Type = "simple";
        ExecStart = "${join}";
        Restart = "on-failure";
        RestartSec = "15";
        RestartSteps = 8;
        RestartMaxDelaySec = "15min";
      };
    };

    networking.firewall.allowedUDPPorts = [ cfg.port ];
  };
}
