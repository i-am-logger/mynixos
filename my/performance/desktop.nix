# my.performance.desktop (LD2e, research/LD1.md): the desktop keeps the CPU under build load.
# Measured on ads-dev1: Hyprland, its shell and the pane builds all sat at weight 100, so a
# build took the desktop's CPU. The login scope is reached by a prefix drop-in (session-.scope),
# not by moving Hyprland under uwsm, whose `uwsm start` bounced logins (3685440).
{ config, lib, utils, ... }:

let
  cfg = config.my.performance.desktop;
  pin = lib.optionalAttrs (cfg.allowedCPUs != null) { AllowedCPUs = cfg.allowedCPUs; };
  mib = n: "${toString n}M";
  # LD2d: the desktop's memory is protected from reclaim and never swapped (measured: Hyprland had
  # 61 MB in zram against 49 MB resident).
  memory = {
    MemoryMin = mib cfg.memoryMinimumMebibytes;
    MemoryLow = mib cfg.memoryLowMebibytes;
    MemorySwapMax = 0;
  };
  # A child's protection is bounded by its ancestors', so they carry the sum beneath them: the
  # login scope and the user manager (which holds desktop.slice).
  carried = factor: {
    MemoryMin = mib (factor * cfg.memoryMinimumMebibytes);
    MemoryLow = mib (factor * cfg.memoryLowMebibytes);
  };
  users = lib.max 1 (lib.length (lib.attrNames (import ../../lib/active-users.nix lib config.my.users)));
  desktop = { CPUWeight = 10000; IOWeight = 1000; } // pin // memory;
  # LD3s: these drop-ins only place a unit; enableDefaultPath would also write nixpkgs' default
  # PATH into them, replacing the user manager's (vogix-desktop then found no `sh`, hyprctl, bash).
  intoDesktop = {
    overrideStrategy = "asDropin";
    enableDefaultPath = false;
    serviceConfig.Slice = "desktop.slice";
  };
  idle = {
    overrideStrategy = "asDropin";
    enableDefaultPath = false;
    serviceConfig.CPUWeight = "idle";
  };
in
{
  config = lib.mkIf cfg.enable {
    systemd = {
      # NixOS has no typed scope option: the section is rendered from the same attrs by nixpkgs'
      # own unit renderer.
      units."session-.scope" = {
        overrideStrategy = "asDropin";
        text = "[Scope]\n" + utils.systemdUtils.lib.attrsToSection desktop;
      };
      # The release slots are transient (systemd-run): a prefix drop-in reaches every one.
      services.nix-daemon.serviceConfig.CPUWeight = "idle";
      # The user manager carries desktop.slice's protection; AllowedCPUs in a user slice needs
      # cpuset delegated to it.
      services."user@" = {
        overrideStrategy = "asDropin";
        serviceConfig = carried 1 // lib.optionalAttrs (cfg.allowedCPUs != null) {
          Delegate = "cpu cpuset io memory pids";
        };
      };
      slices = {
        "user-" = {
          overrideStrategy = "asDropin";
          sliceConfig = carried 2;
        };
        user = {
          overrideStrategy = "asDropin";
          sliceConfig = carried (2 * users);
        };
      };

      user.slices = {
        desktop = {
          description = "The desktop's own services, ahead of every build";
          sliceConfig = desktop;
        };
        panes.sliceConfig.CPUWeight = "idle";
        runs.sliceConfig.CPUWeight = "idle";
        timing = {
          description = "Timed runs at normal weight, among idle builds";
          sliceConfig.CPUWeight = 100;
        };
      };
      user.services = {
        "release-slot-" = idle;
        vogix-desktop = intoDesktop;
        vogix-input = intoDesktop;
        pipewire = intoDesktop;
        pipewire-pulse = intoDesktop;
        wireplumber = intoDesktop;
      };
    };
  };
}
