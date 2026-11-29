# BL2: my.boot.defaultSpecialisation makes a named specialisation the systemd-boot default through
# loader.conf at every boot install, so the host boots into it (login-vogix) without a hand pin. A host
# without the option keeps the plain generation as its default (vm-boot-default-pin).
#
# Heavy (boots a UEFI VM, needs /dev/kvm) => `tests` output:
#   nix build .#tests.<sys>.vm-boot-default-specialisation -L
{ self, inputs, system, nixpkgs, ... }:

let
  pkgs = import nixpkgs {
    inherit system;
    config.allowUnfree = true;
  };
in
pkgs.testers.runNixOSTest {
  name = "vm-boot-default-specialisation";

  node.specialArgs = {
    inherit inputs self pkgs;
    inherit (inputs)
      disko
      impermanence
      vogix
      hypr-vogix
      lanzaboote
      sops-nix
      ;
  };

  nodes.machine = { lib, ... }: {
    imports = [
      self.nixosModules.default
      inputs.home-manager.nixosModules.home-manager
      inputs.sops-nix.nixosModules.sops
    ];

    # A UEFI VM booting through systemd-boot from its own ESP, as ads-dev1 does.
    virtualisation = {
      useBootLoader = true;
      useEFIBoot = true;
    };
    system.stateVersion = "24.11";
    networking.hostName = lib.mkForce "machine";
    # The specialisation the boot install makes the default.
    specialisation.login-vogix.configuration.environment.etc."which-entry".text = "login-vogix";

    home-manager = {
      useUserPackages = true;
      backupFileExtension = "backup";
      extraSpecialArgs = { inherit inputs; };
      sharedModules = [{ home.stateVersion = "24.11"; }];
    };

    my = {
      system.enable = true;
      system.hostname = "machine";
      theming.enable = false;
      boot = {
        uefi = true;
        defaultSpecialisation = "login-vogix";
      };
    };
  };

  testScript = ''
    def booted():
        return machine.succeed("cat /etc/which-entry 2>/dev/null || echo base").strip()

    with subtest("the image's first boot comes up in the default specialisation"):
        machine.wait_for_unit("multi-user.target")
        print(machine.succeed("cat /boot/loader/loader.conf"))
        assert booted() == "login-vogix", f"booted {booted()}, not login-vogix"

    with subtest("after a boot install and a reboot, still the specialisation"):
        machine.succeed("/run/current-system/bin/switch-to-configuration boot")
        machine.shutdown()
        machine.start()
        machine.wait_for_unit("multi-user.target")
        assert booted() == "login-vogix", f"booted {booted()} after a boot install, not login-vogix"
  '';
}
