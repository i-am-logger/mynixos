# The audit rule set is in the kernel after boot (S3), unlocked by default (-e 1, AUD1b), and a switch
# that changes the rules loads them, with no reboot. A host that sets my.security.auditRules.lock gets
# -e 2 instead, and then the loader never reloads (module-eval audit-locked).
#
# Heavy (boots a VM, needs /dev/kvm) => `tests` output:
#   nix build .#tests.<sys>.vm-audit-rules -L
{ self, inputs, system, nixpkgs, ... }:

let
  pkgs = import nixpkgs {
    inherit system;
    config.allowUnfree = true;
  };
in
pkgs.testers.runNixOSTest {
  name = "vm-audit-rules";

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
        auditRules.enable = true;
      };
    };

    # A switch whose rule set differs from the booted one.
    specialisation.changed.configuration.security.audit.rules = [ "-w /var/empty -p wa -k vm_test_changed" ];
  };

  testScript = ''
    machine.wait_for_unit("multi-user.target")
    machine.wait_for_unit("audit-rules-nixos.service")

    machine.succeed("auditctl -s | grep -q '^enabled 1'")
    # AUD1 (security's A4): the backlog never stalls a writer, and overload only logs.
    status = machine.succeed("auditctl -s")
    print(status)
    # AUD1b: 262144 read back also proves the kernel didn't cap it.
    for want in ["backlog_limit 262144", "backlog_wait_time 0", "failure 1", "enabled 1"]:
        assert any(l.strip() == want for l in status.splitlines()), f"auditctl -s lacks '{want}'"
    machine.succeed("auditctl -l | grep -q 'key=root_commands'")
    machine.succeed("auditctl -l | grep -q -- '-k boot$'")

    machine.succeed("/run/current-system/specialisation/changed/bin/switch-to-configuration test")

    machine.succeed("systemctl is-active audit-rules-nixos.service")
    machine.succeed("auditctl -s | grep -q '^enabled 1'")
    machine.succeed("auditctl -l | grep -q 'key=root_commands'")
    # AUD1b: unlocked, so the switch loaded the changed rule live.
    machine.succeed("auditctl -l | grep -q vm_test_changed")
  '';
}
