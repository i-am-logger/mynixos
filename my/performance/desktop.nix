# my.performance.desktop (LD2e, research/LD1.md): the desktop keeps the CPU under build load.
# Measured on ads-dev1: Hyprland, its shell and the pane builds all sat at weight 100, so a
# build took the desktop's CPU. The login scope is reached by a prefix drop-in (session-.scope),
# not by moving Hyprland under uwsm, whose `uwsm start` bounced logins (3685440).
{ config, lib, utils, ... }:

let
  cfg = config.my.performance.desktop;
  pin = lib.optionalAttrs (cfg.allowedCPUs != null) { AllowedCPUs = cfg.allowedCPUs; };
  desktop = { CPUWeight = 10000; IOWeight = 1000; } // pin;
  intoDesktop = {
    overrideStrategy = "asDropin";
    serviceConfig.Slice = "desktop.slice";
  };
  idle = {
    overrideStrategy = "asDropin";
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
      # AllowedCPUs in a user slice needs cpuset delegated to the user manager.
      services."user@" = lib.mkIf (cfg.allowedCPUs != null) {
        overrideStrategy = "asDropin";
        serviceConfig.Delegate = "cpu cpuset io memory pids";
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
