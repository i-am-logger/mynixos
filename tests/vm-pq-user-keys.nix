# A post-quantum user key (ssh-mldsa44-ed25519) in the two places a security key's SSH key is used:
#   1. logging in over SSH to mynixos's sshd (my.network.openssh: hybrid key exchange, publickey only);
#   2. sudo through pam_ssh_agent_auth, with the key in the caller's agent.
#
# The keys are throwaways made inside the VM at test time, so none is in the store or the repository.
# sudo is set up with the two PAM settings my.security.sshAgentSudo writes (my/security/default.nix):
# that option takes its keys from a security-key record at evaluation, and this key exists only at
# run time, so root installs it in the same root-owned file. An ed25519 key goes through the same
# sudo first, so a failure with the ML-DSA key is the key type's and not the setup's.
#
# Each step's result is printed, then the test asserts them all, so the log names every failure.
#
# Heavy (boots a VM, needs /dev/kvm) => `tests` output:
#   nix build .#tests.<sys>.vm-pq-user-keys -L
{ self, inputs, system, nixpkgs, ... }:

let
  pkgs = import nixpkgs {
    inherit system;
    config.allowUnfree = true;
  };
in
pkgs.testers.runNixOSTest {
  name = "vm-pq-user-keys";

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

  nodes.machine = { ... }: {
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
      network.openssh.enable = true;
    };

    users.users.alice = {
      isNormalUser = true;
      extraGroups = [ "wheel" ];
    };

    # What my.security.sshAgentSudo sets (my/security/default.nix).
    security.pam = {
      sshAgentAuth = {
        enable = true;
        authorizedKeysFiles = [ "/etc/sudo-ssh-agent-keys.d/%u" ];
      };
      services.sudo.sshAgentAuth = true;
    };
    # Every sudo authenticates afresh, so the ed25519 run can't let the ML-DSA run through.
    security.sudo.extraConfig = "Defaults timestamp_timeout=0";
  };

  testScript = ''
    import shlex

    def as_alice(command):
        return machine.execute(f"su - alice -c {shlex.quote(command)} 2>&1")

    def sudo_with(key):
        machine.succeed(f"install -m 0444 -o root -g root /home/alice/.ssh/{key}.pub /etc/sudo-ssh-agent-keys.d/alice")
        status, out = as_alice(f"eval $(ssh-agent -s) >/dev/null; ssh-add ~/.ssh/{key} && ssh-add -l; timeout 30 sudo -S true </dev/null; s=$?; ssh-agent -k >/dev/null; exit $s")
        print(f"sudo with {key}: exit {status}\n{out}")
        return status

    machine.wait_for_unit("multi-user.target")
    machine.wait_for_unit("sshd.service")
    machine.succeed("mkdir -p /etc/sudo-ssh-agent-keys.d")
    as_alice("mkdir -m 0700 -p ~/.ssh")
    for key, kind in [("id_mldsa", "mldsa44-ed25519"), ("id_ed25519", "ed25519")]:
        status, out = as_alice(f"ssh-keygen -q -t {kind} -N \"\" -C {key} -f ~/.ssh/{key}")
        assert status == 0, out
    print(as_alice("cut -d' ' -f1 ~/.ssh/id_mldsa.pub")[1])

    results = {}

    with subtest("an ML-DSA user key logs in over SSH"):
        as_alice("cat ~/.ssh/id_mldsa.pub > ~/.ssh/authorized_keys && chmod 0600 ~/.ssh/authorized_keys")
        status, out = as_alice("ssh -v -i ~/.ssh/id_mldsa -o IdentitiesOnly=yes -o BatchMode=yes -o StrictHostKeyChecking=no -o UserKnownHostsFile=/dev/null alice@localhost echo logged-in")
        print(f"login: exit {status}\n{out}")
        print(machine.execute("journalctl -u sshd --no-pager | grep -i 'publickey\\|mldsa\\|error' | tail -n 5")[1])
        results["login"] = status == 0 and "logged-in" in out

    with subtest("control: an ed25519 key in the agent passes sudo"):
        results["sudo-ed25519-control"] = sudo_with("id_ed25519") == 0

    # pam_ssh_agent_auth's own key parser lacks ssh-mldsa44-ed25519 ("key_from_blob: remaining
    # bytes in key blob"), so sudo refuses this key. When it learns the type, this turns red.
    with subtest("an ML-DSA key in the agent is refused by sudo"):
        results["sudo-mldsa-refused"] = sudo_with("id_mldsa") != 0
        print(machine.execute("journalctl --no-pager | grep -i 'pam_ssh_agent_auth' | tail -n 8")[1])

    print(f"RESULTS {results}")
    assert all(results.values()), results
  '';
}
