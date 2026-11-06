# /etc/machine-id survives a reboot on a tmpfs root, and a running host keeps
# its id when it first switches to a configuration that persists it.
#
# The root is a tmpfs and /persist its own disk, mounted in a systemd initrd,
# so a reboot discards everything impermanence does not bind back.
#
# Heavy (boots a VM, needs /dev/kvm) => `tests` output:
#   nix build .#tests.<sys>.vm-machine-id -L
{ self, inputs, system, nixpkgs, ... }:

let
  pkgs = import nixpkgs {
    inherit system;
    config.allowUnfree = true;
  };
in
pkgs.testers.runNixOSTest {
  name = "vm-machine-id";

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

    boot = {
      loader.grub.enable = false;
      initrd.systemd.enable = true;
      # Every boot counts as a first boot, as one that began without a
      # persisted id does to its end, so systemd-machine-id-commit meets the
      # persisted id at every boot and switch.
      kernelParams = [ "systemd.condition_first_boot=true" ];
    };
    # The second subtest switches to this configuration.
    system.switch.enable = true;
    system.stateVersion = "24.11";
    networking.hostName = lib.mkForce "machine";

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
      storage.impermanence.enable = true;
    };
  };

  testScript = ''
    def machine_id():
        return machine.succeed("cat /etc/machine-id").strip()

    def reboot():
        machine.shutdown()
        machine.start()
        machine.wait_for_unit("multi-user.target")

    def commit_not_failed():
        machine.fail("systemctl is-failed --quiet systemd-machine-id-commit.service")

    machine.wait_for_unit("multi-user.target")
    machine.succeed("findmnt -n -o FSTYPE / | grep -qx tmpfs")

    with subtest("a first boot keeps the id it generates"):
        first = machine_id()
        assert len(first) == 32 and first != "uninitialized", f"no id generated: {first!r}"
        reboot()
        assert machine_id() == first, "the machine id changed across a reboot"
        commit_not_failed()
        assert machine.succeed("cat /persist/etc/machine-id").strip() == first, \
            "the id is not the persisted one"
        boots = machine.succeed("journalctl --list-boots --no-pager -q | wc -l").strip()
        assert boots == "2", f"journalctl lists {boots} boots, not the two this id ran"

    with subtest("a running host switching to the persisted id keeps its own"):
        # A host that has run without the id persisted: a plain file on the
        # tmpfs root holds an id, /persist holds none, and impermanence's unit
        # for the file has never run.
        unit = "persist-persist-etc-machine\\x2did.service"
        machine.succeed(
            f"systemctl stop '{unit}'",
            "while findmnt /etc/machine-id >/dev/null; do umount /etc/machine-id; done",
            "rm /persist/etc/machine-id",
            "systemd-id128 new > /etc/machine-id",
        )
        running = machine_id()
        assert running != first

        machine.succeed("/run/current-system/bin/switch-to-configuration test")
        assert machine_id() == running, "the switch replaced the running id"
        assert machine.succeed("cat /persist/etc/machine-id").strip() == running, \
            "the running id did not reach /persist"
        machine.succeed("findmnt /etc/machine-id")
        commit_not_failed()

        # The unit the switch brings in finds the id already in place.
        machine.succeed(f"systemctl start '{unit}'")
        assert machine_id() == running, "impermanence's unit replaced the running id"

        reboot()
        assert machine_id() == running, "the adopted id did not survive a reboot"
        commit_not_failed()
  '';
}
