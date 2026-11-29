# Claude accounts boot cleanly (decisions 0248, 0251): each ~/.claude/accounts/<name>/projects is a bind of
# ~/.claude/projects, with no
# systemd ordering cycle (ads-dev1's gen 49 regression, from the same shape in flake's 0209 module), and
# home-manager comes up after them.
#
# Heavy (boots a VM, needs /dev/kvm) => `tests` output:
#   nix build .#tests.<sys>.vm-claude-projects-binds -L
{ self, inputs, system, nixpkgs, ... }:

let
  pkgs = import nixpkgs {
    inherit system;
    config.allowUnfree = true;
  };
in
pkgs.testers.runNixOSTest {
  name = "vm-claude-projects-binds";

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

  nodes =
    let
      mk = accountProjects: { lib, ... }: {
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

        # A tmpfs root with /persist on its own disk, as on ads-dev1 and yoga: the account folders are
        # impermanence's binds, and the projects binds go over them.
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
          system.enable = true;
          system.hostname = "machine";
          theming.enable = false;
          users.alice = {
            fullName = "Alice Example";
            description = "Alice Example";
            email = "alice@example.com";
            apps.ai.tools.claude-code = {
              enable = true;
              accounts = [ "cdev1" "cdev2" ];
              retiredAccounts = [ "cdev7" "aether5d-cdev1" ];
              inherit accountProjects;
            };
          };
        };
      };
    in
    {
      machine = mk "bind-mount";
      # Link mode (the default): no binds, no prep unit, but the move unit still runs at boot, with
      # the same unit options, so it can't bring the cycle back (architect, BR1c).
      linkmode = mk "link";
    };

  testScript = ''
    p = "/persist/home/alice"
    move_unit = "claude-accounts-move-alice.service"

    def boot_ok():
        machine.wait_for_unit("multi-user.target")
        # ads-dev1's gen 49: the binds before local-fs.target, their prep unit after basic.target, and
        # systemd broke the cycle by dropping jobs, home-manager's among them.
        cycles = machine.execute("journalctl -b --no-pager | grep 'ordering cycle'")[1]
        assert cycles.strip() == "", f"the boot has an ordering cycle:\n{cycles}"
        machine.wait_for_unit("home-manager-alice.service", timeout=60)
        machine.succeed("findmnt -n -o FSTYPE / | grep -qx tmpfs")
        for a in ["cdev1", "cdev2"]:
            machine.succeed(f"mountpoint -q /home/alice/.claude/accounts/{a}/projects")
        machine.fail("ls -d /home/alice/.claude-* 2>/dev/null")

    def moves():
        return machine.execute(f"journalctl -b --no-pager -u {move_unit} | grep -c -- '->'")[1].strip()

    def reboot():
        machine.shutdown()
        machine.start()

    linkmode.start()
    with subtest("link mode: the move unit runs, no cycle, projects is a link"):
        linkmode.wait_for_unit("multi-user.target")
        cycles = linkmode.execute("journalctl -b --no-pager | grep 'ordering cycle'")[1]
        assert cycles.strip() == "", f"link mode has an ordering cycle:\n{cycles}"
        linkmode.succeed("systemctl is-active claude-accounts-move-alice.service")
        linkmode.wait_for_unit("home-manager-alice.service", timeout=60)
        linkmode.succeed("test -L /home/alice/.claude/accounts/cdev1/projects")
        linkmode.fail("mountpoint -q /home/alice/.claude/accounts/cdev1/projects")
        linkmode.fail("systemctl cat claude-projects-binds-check-alice.service")
    linkmode.shutdown()

    with subtest("a fresh boot: binds at the new paths, sharing files, no cycle"):
        boot_ok()
        machine.succeed("su alice -c 'mkdir -p ~/.claude/accounts/cdev1/projects/p && echo note > ~/.claude/accounts/cdev1/projects/p/a.md'")
        assert machine.succeed("cat /home/alice/.claude/projects/p/a.md").strip() == "note", "not the same files"

    with subtest("the binds check passes on a good boot, and fails when a bind is missing"):
        check = "claude-projects-binds-check-alice.service"
        machine.succeed(f"systemctl is-active {check}")
        machine.succeed("systemctl stop 'home-alice-.claude-accounts-cdev2-projects.mount'")
        machine.fail(f"systemctl restart {check}")
        machine.succeed(f"journalctl -b --no-pager -u {check} | grep -q 'ALERT.*cdev2'")
        machine.succeed("systemctl start 'home-alice-.claude-accounts-cdev2-projects.mount'")
        machine.succeed(f"systemctl restart {check}")

    with subtest("the old layout moves once, and the retired folders are archived"):
        # Seed the old layout on /persist: cdev1's own folder (its new one goes first, so only the old
        # one exists), and the two retired accounts.
        machine.succeed("systemctl stop 'home-alice-.claude-accounts-cdev1-projects.mount' || umount /home/alice/.claude/accounts/cdev1/projects")
        machine.succeed(f"rm -rf {p}/.claude/accounts/cdev1")
        machine.succeed(f"install -d -o alice {p}/.claude-cdev1 {p}/.claude-cdev7 {p}/.claude-aether5d-cdev1")
        machine.succeed(f"echo old > {p}/.claude-cdev1/marker")
        reboot()
        boot_ok()
        machine.succeed("test \"$(cat /home/alice/.claude/accounts/cdev1/marker)\" = old")
        machine.fail(f"test -e {p}/.claude-cdev1")
        for a in ["cdev7", "aether5d-cdev1"]:
            machine.succeed(f"ls -d {p}/.claude/archive/accounts/*/{a}")
            machine.fail(f"test -e {p}/.claude-{a}")
        assert moves() == "3", f"expected 3 moves, got {moves()}"

    with subtest("a second boot moves nothing"):
        reboot()
        boot_ok()
        assert moves() == "0", f"the second boot moved again: {moves()}"

    with subtest("both an old and a new folder: the unit fails and touches neither"):
        machine.succeed(f"install -d -o alice {p}/.claude-cdev1 && echo stray > {p}/.claude-cdev1/marker")
        reboot()
        machine.wait_for_unit("multi-user.target")
        machine.succeed(f"systemctl is-failed {move_unit}")
        machine.succeed(f"test \"$(cat {p}/.claude-cdev1/marker)\" = stray")
        machine.succeed("test \"$(cat /home/alice/.claude/accounts/cdev1/marker)\" = old")
  '';
}
