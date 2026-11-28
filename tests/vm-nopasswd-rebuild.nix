# S2b: the passwordless rebuild covers exactly rebuild-system's command lines
# (switch, boot or test of the flake dir, here /etc/nixos), and nothing else:
# another --flake, an extra --option or another action asks for a password.
#
# Heavy (boots a VM, needs /dev/kvm) => `tests` output:
#   nix build .#tests.<sys>.vm-nopasswd-rebuild -L
{ self, inputs, system, nixpkgs, ... }:

let
  pkgs = import nixpkgs {
    inherit system;
    config.allowUnfree = true;
  };
in
pkgs.testers.runNixOSTest {
  name = "vm-nopasswd-rebuild";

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

    my = {
      system.enable = true;
      system.hostname = "machine";
      theming.enable = false;
      security = {
        enable = true;
        nopasswdRebuild = true;
        passwordAuthOnly = true;
      };
      users.alice = {
        fullName = "Alice Example";
        description = "Alice Example";
        email = "alice@example.com";
        admin = true;
      };
    };
  };

  testScript = ''
    machine.wait_for_unit("multi-user.target")
    rebuild = "/run/current-system/sw/bin/nixos-rebuild"
    # Run each as alice with `sudo -n`: a line the rule doesn't cover stops at
    # sudo ("a password is required"); a covered one reaches nixos-rebuild,
    # which then fails fast (this VM has no flake at /etc/nixos). `sudo -l`
    # can't tell them apart: alice's wheel rule allows everything, with a
    # password.
    def asks_password(args):
        out = machine.execute(f"su alice -c 'sudo -n {rebuild} {args}' 2>&1")[1]
        return "a password is required" in out

    for action in ["switch", "boot", "test"]:
        assert not asks_password(f"{action} --flake /etc/nixos"), f"{action} of /etc/nixos asks for a password"
    for args in ["switch --flake /tmp/other", "switch --flake /etc/nixos --option sandbox false", "build-vm"]:
        assert asks_password(args), f"`nixos-rebuild {args}` runs as root without a password"
  '';
}
