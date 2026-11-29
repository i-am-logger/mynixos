{ config, lib, pkgs, ... }:

with lib;

let
  cfg = config.my.boot;
  # Lanzaboote replaces systemd-boot, so the bootloader choice follows the live
  # secure-boot flag. There used to be a second `my.boot.secure` switch here that
  # nothing set, and which read `false` on a host with secure boot ON.
  secure = config.my.security.secureBoot.enable;
in
{
  config = mkMerge [
    (mkIf cfg.uefi {
      boot.loader.efi.canTouchEfiVariables = true;
    })

    (mkIf (cfg.uefi && !secure) {
      boot.loader.systemd-boot = {
        enable = true;
        # BL1: a firmware default pinned with `bootctl set-default` (LoaderEntryDefault) outranks
        # loader.conf's default, so systemd-boot kept booting the pinned entry whatever was installed
        # since. Each boot install clears it, so every `nixos-rebuild boot` becomes the default by
        # itself. A host without a pin is left as it is.
        extraInstallCommands = mkIf config.boot.loader.efi.canTouchEfiVariables ''
          if [ -e /sys/firmware/efi/efivars/LoaderEntryDefault-4a67b082-0a4c-41cf-b6c7-440b29bb8c4f ]; then
            ${pkgs.systemd}/bin/bootctl set-default ""
            echo "boot install: cleared the firmware's pinned default entry (LoaderEntryDefault)"
          fi
        '';
      };
    })

    (mkIf secure {
      boot.loader.systemd-boot.enable = mkForce false;
    })
  ];
}
