# BL1: a boot install clears the firmware's LoaderEntryDefault pin (`bootctl set-default`), so every
# `nixos-rebuild boot` becomes the default by itself. A pinned default made systemd-boot keep booting
# the pinned entry whatever was installed since. A host without a pin is left as it is.
#
# Heavy (boots a UEFI VM, needs /dev/kvm) => `tests` output:
#   nix build .#tests.<sys>.vm-boot-default-pin -L
{ self, inputs, system, nixpkgs, ... }:

let
  pkgs = import nixpkgs {
    inherit system;
    config.allowUnfree = true;
  };
in
pkgs.testers.runNixOSTest {
  name = "vm-boot-default-pin";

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
    # A second boot entry to pin the firmware's default to.
    specialisation.pinned.configuration.environment.etc."which-entry".text = "pinned";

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
      boot.uefi = true;
    };
  };

  testScript = ''
    var = "/sys/firmware/efi/efivars/LoaderEntryDefault-4a67b082-0a4c-41cf-b6c7-440b29bb8c4f"

    def booted():
        return machine.succeed("cat /etc/which-entry 2>/dev/null || echo base").strip()

    machine.wait_for_unit("multi-user.target")

    with subtest("no pin: the boot install leaves the firmware default unset"):
        machine.fail(f"test -e {var}")
        machine.succeed("/run/current-system/bin/switch-to-configuration boot")
        machine.fail(f"test -e {var}")

    with subtest("a pinned default is cleared by the next boot install"):
        # Entries are named by hash; the specialisation's names itself inside.
        entry = machine.succeed("basename $(grep -l pinned /boot/loader/entries/*.conf)").strip()
        machine.succeed(f"bootctl set-default {entry}")
        machine.succeed(f"test -e {var}")
        machine.succeed("/run/current-system/bin/switch-to-configuration boot")
        machine.fail(f"test -e {var}")
        machine.shutdown()
        machine.start()
        machine.wait_for_unit("multi-user.target")
        assert booted() == "base", f"the pinned entry booted after a boot install: {booted()}"
  '';
}
