# HX1: a switch after a graphical session has started fails (exit 4), because home-manager finds
# ~/.config/helix/config.toml rewritten and refuses to clobber it (found in LD2b's F4t gate). The
# node is LD2b's rig with helix on: one `switch-to-configuration test` must succeed. Red on vogix
# 5a64057, whose runtime apply re-links config.toml (77c922c); green on mynixos's pin 9fe5be6 and
# once vogix's helix entry owns only themes/vogix.toml (core's row).
#
# Heavy (boots a VM with Hyprland, needs /dev/kvm) => `tests` output:
#   nix build .#tests.<sys>.vm-helix-switch -L
{ self, inputs, system, nixpkgs, ... }:

let
  pkgs = import nixpkgs {
    inherit system;
    config.allowUnfree = true;
  };
in
pkgs.testers.runNixOSTest {
  name = "vm-helix-switch";

  # Mirrors lib/mkSystem.nix WITHOUT pkgs (see harness notes above).
  node.specialArgs = {
    inherit inputs self;
    inherit (inputs)
      disko
      impermanence
      vogix
      hypr-vogix
      lanzaboote
      sops-nix
      ;
  };
  node.pkgsReadOnly = false;

  nodes.machine = { lib, ... }: {
    imports = [
      self.nixosModules.default
      inputs.home-manager.nixosModules.home-manager
      inputs.sops-nix.nixosModules.sops
    ];

    nixpkgs.hostPlatform = system;

    boot.loader.grub.enable = false;
    system.stateVersion = "24.11";
    networking.hostName = lib.mkForce "vmhelix";

    # vogix's rig (desktop-hyprland.nix): Hyprland on a software-rendered virtio-gpu, 16 vCPUs here
    # for LD2's build load.
    virtualisation = {
      memorySize = 4096;
      cores = 4;
      qemu.options = [ "-vga none" "-device virtio-gpu-pci,xres=1280,yres=800" ];
    };

    environment.systemPackages = [ pkgs.jq ];
    # The session's environment for commands run as dana, as vogix's rig reads it.
    environment.etc."desktop-session.sh".text = ''
      export XDG_RUNTIME_DIR=/run/user/$(id -u)
      export DBUS_SESSION_BUS_ADDRESS=unix:path=$XDG_RUNTIME_DIR/bus
      eval "$(systemctl --user show-environment \
        | grep -E '^(WAYLAND_DISPLAY|HYPRLAND_INSTANCE_SIGNATURE|XDG_CURRENT_DESKTOP|XDG_SESSION_TYPE)=' \
        | sed 's/^/export /')"
    '';

    home-manager = {
      useUserPackages = true;
      # No backupFileExtension: a backup would hide the collision this test is for (architect, HX1).
      extraSpecialArgs = { inherit inputs; };
      sharedModules = [{ home.stateVersion = "24.11"; }];
    };

    my = {
      system.enable = true;
      system.hostname = "vmhelix";
      theming = {
        enable = true;
        vogix.enable = true;
      };
      environment.login = {
        backend = "greetd";
        look = "stock";
      };
      users.dana = {
        fullName = "Dana Example";
        description = "Dana Example";
        email = "dana@example.com";
        graphical.enable = true;
        apps = {
          graphical = {
            windowManagers.hyprland.configType = "lua";
            editors.helix.enable = true;
          };
          terminal = {
            sysinfo.btop.enable = false;
            visualizers.cava.enable = false;
          };
        };
      };
    };

    home-manager.users.dana.programs.vogix.appearance.prebuiltThemes = [ "yoga" ];
    users.users.dana.initialPassword = "vogix-test";
    # greetd starts the session as on the hosts, past the greeter, as vogix's rig does:
    # my.environment.login.autologin sets services.displayManager.autoLogin, which greetd ignores.
    services.greetd.settings.initial_session = {
      command = "start-hyprland";
      user = "dana";
    };

    # F4t's deploy, as vogix's rig makes it: it changes the shell's unit (ExecStart).
    specialisation.switched.configuration.home-manager.users.dana.programs.vogix.desktop.detailedLogs =
      lib.mkForce true;
  };

  testScript = ''
    import shlex

    def user(cmd):
        return "su - dana -c " + shlex.quote(". /etc/desktop-session.sh; " + cmd)

    machine.wait_for_unit("multi-user.target")
    machine.wait_until_succeeds(user("hyprctl -j monitors | jq -e 'length > 0'"), timeout=180)
    machine.wait_until_succeeds(user("vogix desktop status | grep -q 'shell: running'"), timeout=180)

    with subtest("a switch after the session started succeeds (helix's config is not clobbered)"):
        print(machine.succeed("ls -la /home/dana/.config/helix/; readlink /home/dana/.config/helix/config.toml || echo NOT-A-LINK"))
        print(machine.succeed("journalctl -b --no-pager -o cat | grep -iE 'helix|config.toml' | tail -20 || true"))
        status, out = machine.execute("/run/current-system/specialisation/switched/bin/switch-to-configuration test 2>&1")
        print(f"switch exit {status}")
        assert status == 0, f"switch-to-configuration test exited {status}: {out[-600:]}"
  '';
}
