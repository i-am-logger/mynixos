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
    # What nixos-rebuild itself prints for a flake dir with no flake.nix.
    NIXOS_REBUILD_ERROR = "error: could not find a flake.nix file"
    # Run each as alice with `sudo -n`: a line the rule doesn't cover stops at
    # sudo ("a password is required"); a covered one reaches nixos-rebuild,
    # which then fails fast (this VM has no flake at /etc/nixos). `sudo -l`
    # can't tell them apart: alice's wheel rule allows everything, with a
    # password.
    def run(args, pre=""):
        out = machine.execute(f"su alice -c 'sudo -n {pre}{rebuild} {args}' 2>&1")[1]
        print(f"--- sudo -n {pre}nixos-rebuild {args}:\n{out}")
        return out

    # A covered line runs nixos-rebuild itself, which then fails on the missing
    # flake: its own error must show, not sudo's or su's (S2Bt 1).
    for action in ["switch", "boot", "test"]:
        out = run(f"{action} --flake /etc/nixos")
        assert "a password is required" not in out, f"{action} of /etc/nixos asks for a password"
        assert "sudo:" not in out and "su:" not in out, f"{action} failed in sudo or su, not nixos-rebuild: {out}"
        assert NIXOS_REBUILD_ERROR in out, f"{action} never reached nixos-rebuild: {out}"
    for args in ["switch --flake /tmp/other", "switch --flake /etc/nixos --option sandbox false", "build-vm"]:
        assert "a password is required" in run(args), f"`nixos-rebuild {args}` runs as root without a password"
    # No SETENV on the pinned lines: the caller can't carry its environment or
    # set NIX_CONFIG into a root rebuild (S2Bt 2).
    for pre in ["-E ", "NIX_CONFIG=sandbox=false "]:
        out = run("switch --flake /etc/nixos", pre)
        assert "not allowed" in out and NIXOS_REBUILD_ERROR not in out, f"`sudo -n {pre}…` was let through: {out}"
  '';
}
