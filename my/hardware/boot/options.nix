{ lib, ... }:

{
  boot = {
    uefi = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Enable UEFI boot (default: true)";
    };
    defaultSpecialisation = lib.mkOption {
      type = lib.types.nullOr (lib.types.strMatching "[A-Za-z0-9_-]+");
      default = null;
      example = "login-vogix";
      description = ''
        A specialisation of this host that systemd-boot boots by default: each boot install points
        loader.conf's default at the newest generation's entry for it (BL2). It must name one of
        `specialisation`. null keeps the plain generation as the default.
      '';
    };
  };
}
