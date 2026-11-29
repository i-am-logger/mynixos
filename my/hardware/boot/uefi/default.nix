{ config, lib, pkgs, ... }:

with lib;

let
  cfg = config.my.boot;
  # Lanzaboote replaces systemd-boot, so the bootloader choice follows the live
  # secure-boot flag. There used to be a second `my.boot.secure` switch here that
  # nothing set, and which read `false` on a host with secure boot ON.
  secure = config.my.security.secureBoot.enable;
  special = cfg.defaultSpecialisation;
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

    # BL2: the builder makes a specialisation the default only when it is the config being
    # installed. extraInstallCommands runs after it with the same arguments ($1 is the new
    # toplevel), so it finds the entry whose init is $1/specialisation/<name> and points
    # loader.conf there: `preferred` under boot counting (`default nixos-*` stays the fallback),
    # `default` otherwise. No entry found: loader.conf is left as the builder wrote it.
    # Only the top-level system installs the boot loader; a specialisation is evaluated again on
    # its own (config.isSpecialisation), with no specialisations of its own to name.
    (mkIf (cfg.uefi && !secure && special != null && !config.isSpecialisation) {
      assertions = [{
        assertion = config.specialisation ? ${special};
        message = "my.boot.defaultSpecialisation = \"${special}\" names no specialisation of this host (has: ${concatStringsSep ", " (attrNames config.specialisation)}).";
      }];
      boot.loader.systemd-boot.extraInstallCommands = ''
        conf=${config.boot.loader.efi.efiSysMountPoint}/loader/loader.conf
        spec=$(${pkgs.coreutils}/bin/readlink -f "$1/specialisation/${special}")
        entry=$(${pkgs.gnugrep}/bin/grep -l -F "init=$spec/init" ${config.boot.loader.efi.efiSysMountPoint}/loader/entries/*.conf | ${pkgs.coreutils}/bin/head -1)
        if [ -n "$entry" ]; then
          id=$(${pkgs.coreutils}/bin/basename "$entry")
          if ${pkgs.gnugrep}/bin/grep -q '^preferred ' "$conf"; then
            ${pkgs.gnused}/bin/sed -i "s|^preferred .*|preferred $id|" "$conf"
          else
            ${pkgs.gnused}/bin/sed -i "s|^default .*|default $id|" "$conf"
          fi
          echo "boot install: the default entry is ${special} ($id)"
        else
          echo "boot install: no entry for specialisation ${special}; loader.conf left as is" >&2
        fi
      '';
    })

    (mkIf secure {
      boot.loader.systemd-boot.enable = mkForce false;
    })
  ];
}
