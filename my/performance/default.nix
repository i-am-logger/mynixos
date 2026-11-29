{ config, lib, pkgs, ... }:

with lib;

let
  cfg = config.my.performance;
in
{
  # runs.slice is its own switch (my.performance.runs.budget), not gated on
  # `enable`, so a budget is never a silent no-op.
  imports = [ ./runs.nix ./panes.nix ./desktop.nix ./writeback.nix ];

  config = mkIf cfg.enable {
    # Kernel and memory optimizations
    boot.kernel.sysctl = {
      # Network optimizations - BBR congestion control
      "net.core.default_qdisc" = mkDefault "fq";
      "net.ipv4.tcp_congestion_control" = mkDefault "bbr";

      # Note: fs.inotify.max_user_watches is set to 524288 by nixpkgs default

      # I/O and memory optimizations
      "vm.swappiness" = mkDefault 1;
      "vm.vfs_cache_pressure" = mkDefault 50;
      "vm.dirty_background_ratio" = mkDefault 3;
      "vm.dirty_ratio" = mkDefault 8;
      "vm.transparent_hugepage" = mkDefault "madvise";
      # Note: vm.max_map_count is set to 1048576 by nixpkgs default
    };

    # zram compressed swap (15% of RAM by default)
    zramSwap = {
      enable = mkDefault true;
      memoryPercent = mkDefault cfg.zramPercent;
    };

    systemd = {
      # Keep the per-user manager off the OOM killer's target list. If
      # user@UID.service is killed the whole user-service cohort dies with it,
      # and systemd does not auto-restart it (kernel OOM is excluded from
      # Restart=). The upstream default OOMScoreAdjust=100 makes it a preferred
      # victim; -900 disfavours it (not -1000 — the kernel inherits that to
      # unprivileged children which then cannot raise it back).
      # ManagedOOMPreference steers systemd-oomd, a separate killer.
      services."user@" = {
        overrideStrategy = "asDropin";
        serviceConfig = {
          OOMScoreAdjust = mkForce (-900);
          ManagedOOMPreference = "avoid";
        };
      };

      # Only the manager. A user manager starts its services at its own value
      # plus 100, so -900 would reach every user service, test and check as
      # -800, and the kernel would kill the desktop session (at 0) before a
      # runaway service. 200 is what the services get under the upstream
      # OOMScoreAdjust=100 (yoga 1212ed2).
      user.settings.Manager.DefaultOOMScoreAdjust = 200;

      # vmtouch RAM caching service - keeps system closure in RAM for fast access
      services.nix-system-ram = mkIf cfg.vmtouchCache {
        description = "Load current system closure into RAM";
        wantedBy = [ "multi-user.target" ];
        after = [ "local-fs.target" ];

        serviceConfig = {
          Type = "oneshot";
          RemainAfterExit = true;
          ExecStart = pkgs.writeShellScript "cache-system" ''
            # Cache current system
            ${pkgs.vmtouch}/bin/vmtouch -dl $(readlink -f /run/current-system)

            # Also cache current user profile (if exists)
            for user in ${concatStringsSep " " (attrNames config.my.users)}; do
              if [ -d /nix/var/nix/profiles/per-user/$user ]; then
                ${pkgs.vmtouch}/bin/vmtouch -dl /nix/var/nix/profiles/per-user/$user/profile
              fi
            done

            # Cache Firefox if installed (match exact package name pattern)
            for f in /nix/store/*-firefox-unwrapped-*/; do
              [ -d "$f" ] && ${pkgs.vmtouch}/bin/vmtouch -dl "$f" 2>/dev/null
            done

            # Report status
            echo "Current system closure size:"
            ${pkgs.nix}/bin/nix path-info -Sh /run/current-system
          '';
          ExecStop = pkgs.writeShellScript "uncache-system" ''
            ${pkgs.vmtouch}/bin/vmtouch -e $(readlink -f /run/current-system)
            for user in ${concatStringsSep " " (attrNames config.my.users)}; do
              if [ -d /nix/var/nix/profiles/per-user/$user ]; then
                ${pkgs.vmtouch}/bin/vmtouch -e /nix/var/nix/profiles/per-user/$user/profile
              fi
            done
            for f in /nix/store/*-firefox-unwrapped-*/; do
              [ -d "$f" ] && ${pkgs.vmtouch}/bin/vmtouch -e "$f" 2>/dev/null
            done
          '';

          MemoryMax = "16G";
          Restart = "no";
          TimeoutStartSec = "5m";
        };
      };

      # Disable auto-generated timer (service runs once at boot)
      timers.nix-system-ram = mkIf cfg.vmtouchCache {
        enable = false;
        timerConfig = { };
      };
    };
  };
}
