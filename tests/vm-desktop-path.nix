# LD3s (.build/myoslabs-architect/ld3r/diagnosis.md): my.performance.desktop's drop-ins (a unit moved
# into desktop.slice, a release slot made idle) are NixOS-level user units, and nixpkgs wrote its
# default PATH into each (enableDefaultPath), replacing the user manager's. vogix-desktop then ran with
# coreutils, findutils, grep, sed and systemd only: every bare command it ran failed ("binary could not
# be found"). The units must keep the user manager's PATH, and a release slot must find `sh`.
#
# Heavy (boots a VM, needs /dev/kvm) => `tests` output:
#   nix build .#tests.<sys>.vm-desktop-path -L
{ self, inputs, system, nixpkgs, ... }:

let
  pkgs = import nixpkgs {
    inherit system;
    config.allowUnfree = true;
  };
in
pkgs.testers.runNixOSTest {
  name = "vm-desktop-path";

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
    users.users.alice.linger = true;

    home-manager = {
      useUserPackages = true;
      extraSpecialArgs = { inherit inputs; };
      sharedModules = [{ home.stateVersion = "24.11"; }];
      # A stand-in for vogix's own unit: home-manager's, which my.performance.desktop's drop-in
      # places in desktop.slice.
      users.alice.systemd.user.services.vogix-desktop = {
        Service.ExecStart = "${pkgs.coreutils}/bin/sleep infinity";
        Install.WantedBy = [ "default.target" ];
      };
    };

    my = {
      system.enable = true;
      system.hostname = "machine";
      theming.enable = false;
      performance.desktop.enable = true;
      users.alice = {
        fullName = "Alice Example";
        description = "Alice Example";
        email = "alice@example.com";
      };
    };
  };

  testScript = ''
    user = "systemctl --user --machine=alice@.host"

    def path_of(pid):
        env = machine.succeed(f"tr '\\0' '\\n' < /proc/{pid}/environ")
        return next((l[5:] for l in env.splitlines() if l.startswith("PATH=")), "")

    machine.wait_for_unit("user@1000.service")
    machine.wait_until_succeeds(f"{user} is-active vogix-desktop.service")
    manager = next(l[5:] for l in machine.succeed(f"{user} show-environment").splitlines() if l.startswith("PATH="))
    print(f"the user manager's PATH: {manager}")

    with subtest("a unit in desktop.slice keeps the user manager's PATH"):
        assert machine.succeed(f"{user} show -p Slice --value vogix-desktop.service").strip() == "desktop.slice"
        pid = machine.succeed(f"{user} show -p MainPID --value vogix-desktop.service").strip()
        got = path_of(pid)
        print(f"vogix-desktop's PATH: {got}")
        assert got == manager, "vogix-desktop's PATH is not the user manager's"

    with subtest("an idle release slot's script gets it too, and finds a bare command"):
        # systemd resolves ExecStart from its own search path; release starts an absolute bash, and
        # its script then runs bare commands through the PATH it was given.
        machine.succeed("systemd-run --user --machine=alice@.host --wait --quiet --unit=release-slot-B -- /bin/sh -c 'echo \"$PATH\" > /tmp/slot-path; command -v sh > /tmp/slot-sh'")
        got = machine.succeed("cat /tmp/slot-path").strip()
        print(f"release-slot-B's PATH: {got}")
        assert got == manager, "release-slot-B's PATH is not the user manager's"
        machine.succeed("test -s /tmp/slot-sh")
  '';
}
