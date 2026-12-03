# sops-nix decrypts a secret sealed to an age ML-KEM-768 + X25519 (hybrid post-quantum)
# recipient, through my.secrets with an age key file, as a host does at activation.
#
# The identity is a throwaway made inside the VM at test time, so no key is in the store or
# the repository. Our sops seals the secret to its age1pq1 recipient; activation's
# sops-install-secrets must then put the value at /run/secrets/probe.
#
# Heavy (boots a VM, needs /dev/kvm) => `tests` output:
#   nix build .#tests.<sys>.vm-sops-age-pq -L
{ self, inputs, system, nixpkgs, ... }:

let
  pkgs = import nixpkgs {
    inherit system;
    config.allowUnfree = true;
  };
in
pkgs.testers.runNixOSTest {
  name = "vm-sops-age-pq";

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

  nodes.machine = { pkgs, ... }: {
    imports = [
      self.nixosModules.default
      inputs.home-manager.nixosModules.home-manager
      inputs.sops-nix.nixosModules.sops
    ];

    boot.loader.grub.enable = false;
    system.stateVersion = "24.11";
    home-manager.sharedModules = [{ home.stateVersion = "24.11"; }];
    my = {
      theming.enable = false;
      system.hostname = "machine"; # the test driver names the node machine
      secrets = {
        enable = true;
        defaultSopsFile = "/var/lib/sops/secrets.yaml";
        ageKeyFile = "/var/lib/sops/keys.txt";
      };
    };
    sops.secrets.probe = { };

    # Test tools only: a host has no sops CLI.
    environment.systemPackages = [ pkgs.sops pkgs.age ];
  };

  testScript = ''
    machine.wait_for_unit("multi-user.target")

    with subtest("a throwaway hybrid identity seals the secret"):
        machine.succeed("mkdir -p /var/lib/sops && age-keygen -pq -o /var/lib/sops/keys.txt")
        recipient = machine.succeed("age-keygen -y /var/lib/sops/keys.txt").strip()
        assert recipient.startswith("age1pq1"), recipient
        machine.succeed("printf 'probe: sealed-to-ml-kem\\n' > /tmp/plain.yaml")
        machine.succeed(f"sops --encrypt --age {recipient} /tmp/plain.yaml > /var/lib/sops/secrets.yaml")
        machine.succeed("rm /tmp/plain.yaml")
        machine.succeed("grep -q 'recipient: age1pq1' /var/lib/sops/secrets.yaml")

    with subtest("activation decrypts it with sops-install-secrets"):
        machine.succeed("/run/current-system/activate")
        value = machine.succeed("cat /run/secrets/probe").strip()
        assert value == "sealed-to-ml-kem", value
  '';
}
