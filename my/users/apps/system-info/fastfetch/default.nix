args:

(import ../../../../../lib/mk-app.nix).mkApp args {
  path = "terminal.sysinfo.fastfetch";
  option = {
    name = "fastfetch";
    default = false;
    description = "Fastfetch system info";
    persistedDirectories = [ ];
  };
  home = { lib, pkgs, ... }:
    let
      inherit (pkgs.stdenv.hostPlatform) isLinux;

      # fastfetch with the m'yos logo: the PNG drawn as an image (kitty graphics, or chafa), and
      # the ASCII mark from the wrapper when output is not a terminal (packages/fastfetch-myos)
      fastfetchMyos = pkgs.callPackage ../../../../../packages/fastfetch-myos { };
      myosLogos = pkgs.callPackage ../../../../../packages/myos-logos { };
      logo = {
        type = "auto";
        source = "${myosLogos}/share/myos/logos/myos.png";
        padding.top = 1;
      };

      # Boot modules: systemd-boot manager, and a Secure Boot check.
      #
      # `${pkgs.systemd}` is a store-path interpolation, so it is forced as soon
      # as this string is evaluated -- and pkgs.systemd does not exist on darwin.
      # Building it inside `lib.optionalString isLinux` is what keeps fastfetch
      # evaluable on macOS: optionalString does not force its second argument
      # when the condition is false.
      #
      # Nothing here has a macOS analogue anyway: there is no bootctl, no
      # UEFI Secure Boot, and no login manager to report.
      bootModules = lib.optionalString isLinux ''
          {
            "type": "bootmgr",
            "key": "      Bootmgr",
            "keyColor": "reset_"
          },
          {
            "type": "command",
            "key": "  \u001b[1mSecure Boot\u001b[0m",
            "text": "${pkgs.writeShellScript "fastfetch-secureboot" ''
          status=$(${pkgs.systemd}/bin/bootctl status 2>/dev/null | ${pkgs.gawk}/bin/awk '/Secure Boot:/ {print $3; exit}')
          case "$status" in
            enabled)  printf '\033[32m\033[1mEnabled\033[0m' ;;
            disabled) printf '\033[31m\033[1m\033[5mDisabled\033[0m' ;;
            *)        printf '\033[33m\033[1mUnknown\033[0m' ;;
          esac
        ''}"
          },
      '';

      loginManagerModule = lib.optionalString isLinux ''
        {
          "type": "lm",
          "key": "Login Manager",
          "keyColor": "reset_"
        },
      '';

      # /boot and /persist are NixOS layout; macOS has neither.
      bootDiskModule = lib.optionalString isLinux ''
        {
          "type": "disk",
          "key": "         Disk",
          "keyColor": "reset_",
          "folders": "/boot",
          "hideFolders": [],
          "format": "{size-percentage-bar} [   /boot] {size-used} / {size-total} ({size-percentage}) - {filesystem}"
        },
      '';

      persistDiskModule = lib.optionalString isLinux ''
        {
          "type": "disk",
          "key": "         Disk",
          "keyColor": "reset_",
          "folders": "/persist",
          "format": "{size-percentage-bar} [/persist] {size-used} / {size-total} ({size-percentage}) - {filesystem}"
        },
      '';
    in
    {
      home.packages = [ fastfetchMyos ];

      # Configure fastfetch with the m'yos logo and categorized system info
      xdg.configFile."fastfetch/config.jsonc".text = ''
        {
          "$schema": "https://github.com/fastfetch-cli/fastfetch/raw/dev/doc/json_schema.json",
          "logo": ${builtins.toJSON logo},
          "display": {
            "separator": "  ",
            "percent": {
              "type": 3,
              "green": 60,
              "yellow": 80
            },
            "color": {
              "keys": "default"
            }
          },
          "modules": [
            {
              "type": "title",
              "format": "{user-name}@{host-name}"
            },
            "separator",
            {
              "type": "custom",
              "format": "       \u001b[1m\u001b[4mSystem\u001b[0m"
            },
            {
              "type": "os",
              "key": "           OS",
              "format": "\u001b[1m{3} {12}\u001b[0m"
            },
            {
              "type": "host",
              "key": "         Host",
              "keyColor": "reset_",
              "format": "{2}"
            },
            {
              "type": "uptime",
              "key": "       Uptime",
              "format": "\u001b[1m{10}\u001b[0m"
            },
            ${bootModules}
            {
              "type": "kernel",
              "key": "       Kernel",
              "keyColor": "reset_"
            },
            ${loginManagerModule}
            {
              "type": "shell",
              "key": "        Shell",
              "keyColor": "reset_"
            },
            {
              "type": "packages",
              "key": "     Packages",
              "keyColor": "reset_"
            },
            "break",
            {
              "type": "custom",
              "format": "     \u001b[1m\u001b[4mHardware\u001b[0m"
            },
            {
              "type": "cpu",
              "key": "          CPU",
              "keyColor": "reset_"
            },
            {
              "type": "gpu",
              "key": "          GPU",
              "keyColor": "reset_"
            },
            {
              "type": "display",
              "key": "      Display",
              "keyColor": "reset_"
            },
            {
              "type": "memory",
              "key": "       Memory",
              "keyColor": "reset_"
            },
            {
              "type": "swap",
              "key": "         Swap",
              "keyColor": "reset_"
            },
            {
              "type": "disk",
              "key": "         Disk",
              "keyColor": "reset_",
              "folders": "/",
              "format": "{size-percentage-bar} [       /] {size-used} / {size-total} ({size-percentage}) - {filesystem}"
            },
            ${bootDiskModule}
            {
              "type": "disk",
              "key": "         Disk",
              "keyColor": "reset_",
              "folders": "/nix",
              "format": "{size-percentage-bar} [    /nix] {size-used} / {size-total} ({size-percentage}) - {filesystem}"
            },
            ${persistDiskModule}
            {
              "type": "battery",
              "key": "      Battery",
              "keyColor": "reset_"
            },
            {
              "type": "keyboard",
              "key": "          USB",
              "keyColor": "reset_"
            },
            {
              "type": "camera",
              "key": "       Camera",
              "keyColor": "reset_"
            },
            "break",
            {
              "type": "custom",
              "format": "      \u001b[1m\u001b[4mDesktop\u001b[0m"
            },
            {
              "type": "wm",
              "key": "           WM",
              "keyColor": "reset_"
            },
            {
              "type": "wmtheme",
              "key": "     WM Theme",
              "keyColor": "reset_"
            },
            {
              "type": "theme",
              "key": "        Theme",
              "keyColor": "reset_"
            },
            {
              "type": "font",
              "key": "    Font (Qt)",
              "keyColor": "reset_",
              "format": "{1}"
            },
            {
              "type": "font",
              "key": "   Font (GTK)",
              "keyColor": "reset_",
              "format": "{2}"
            },
            {
              "type": "terminal",
              "key": "     Terminal",
              "keyColor": "reset_"
            },
            {
              "type": "terminalfont",
              "key": "    Term Font",
              "keyColor": "reset_"
            },
            "break",
            {
              "type": "colors",
              "symbol": "block",
              "paddingLeft": 15,
              "block": {
                "width": 3,
                "range": [0, 15]
              }
            },
            "break",
            {
              "type": "media",
              "key": "               ♫",
              "keyColor": "reset_",
              "format": "\u001b[1mPlaying now - {artist} - {title}\u001b[0m"
            }
          ]
        }
      '';
    };
}
