# SSH1: on a tmpfs root with an empty /persist, sshd starts at first boot, and its host key
# survives a reboot. Only the host keys are persisted: a persisted /etc/ssh was a bind over the
# directory after activation wrote sshd_config's link there, so sshd found no config.
#
# Heavy (boots a VM, needs /dev/kvm) => `tests` output:
#   nix build .#tests.<sys>.vm-ssh-host-keys -L
{ self, inputs, system, nixpkgs, ... }:

let
  pkgs = import nixpkgs {
    inherit system;
    config.allowUnfree = true;
  };
in
pkgs.testers.runNixOSTest {
  name = "vm-ssh-host-keys";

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

    boot.loader.grub.enable = false;
    system.stateVersion = "24.11";
    networking.hostName = lib.mkForce "machine";

    home-manager = {
      useUserPackages = true;
      backupFileExtension = "backup";
      extraSpecialArgs = { inherit inputs; };
      sharedModules = [{ home.stateVersion = "24.11"; }];
    };

    # A tmpfs root with an empty /persist on its own disk, as a fresh install on ads-dev1 or yoga.
    virtualisation = {
      diskImage = null;
      emptyDiskImages = [{
        size = 128;
        driveConfig.deviceExtraOpts.serial = "persist";
      }];
      fileSystems."/persist" = {
        device = "/dev/disk/by-id/virtio-persist";
        fsType = "ext4";
        autoFormat = true;
        neededForBoot = true;
      };
    };

    my = {
      storage.impermanence.enable = true;
      network.openssh.enable = true;
      system.enable = true;
      system.hostname = "machine";
      theming.enable = false;
    };
  };

  testScript = ''
    def fingerprint():
        return machine.succeed("ssh-keygen -lf /etc/ssh/ssh_host_ed25519_key.pub").split()[1]

    with subtest("a first boot on an empty /persist starts sshd"):
        machine.wait_for_unit("sshd.service")
        machine.succeed("test -s /etc/ssh/sshd_config")
        machine.fail("mountpoint -q /etc/ssh")
        machine.succeed("test -s /persist/etc/ssh/ssh_host_ed25519_key")
        first = fingerprint()

    with subtest("the host key survives a reboot"):
        machine.shutdown()
        machine.start()
        machine.wait_for_unit("sshd.service")
        assert fingerprint() == first, "the host key changed across the reboot"
  '';
}
