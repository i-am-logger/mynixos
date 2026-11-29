# IN1b (.build/flake-1b/in1/diagnosis.md): a 0-byte networks/<name>/dnsmasq.pid, left by an interrupted
# stop in the persisted /var/lib/incus, made incus fail to read it as YAML, so incus-preseed failed at every
# boot and incusbr0 had no DHCP or DNS. incus.service now deletes only an empty pid file before it starts:
# incus has KillMode=process, so a running dnsmasq outlives a restart and is re-adopted from its
# non-empty file, which must stay.
#
# Heavy (boots a VM, needs /dev/kvm) => `tests` output:
#   nix build .#tests.<sys>.vm-incus-pidfile -L
{ self, inputs, system, nixpkgs, ... }:

let
  pkgs = import nixpkgs {
    inherit system;
    config.allowUnfree = true;
  };
in
pkgs.testers.runNixOSTest {
  name = "vm-incus-pidfile";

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
    virtualisation.memorySize = 2048;
    environment.systemPackages = [ pkgs.busybox ];

    home-manager = {
      useUserPackages = true;
      extraSpecialArgs = { inherit inputs; };
      sharedModules = [{ home.stateVersion = "24.11"; }];
    };

    my = {
      system.enable = true;
      system.hostname = "machine";
      theming.enable = false;
      virtualisation.incus = {
        enable = true;
        storage = "dir";
      };
    };
  };

  testScript = ''
    pid = "/var/lib/incus/networks/incusbr0/dnsmasq.pid"

    machine.wait_for_unit("incus-preseed.service")
    machine.wait_until_succeeds(f"test -s {pid} && pgrep -x dnsmasq")

    with subtest("an empty dnsmasq.pid left by an interrupted stop is cleared before incus starts"):
        # What ads-dev1's persisted /var/lib/incus held: incus stopped, its dnsmasq gone, the
        # file emptied. incus.service has KillMode=process, so the dnsmasq is killed by hand.
        machine.succeed("systemctl stop incus.service incus.socket")
        machine.succeed("pkill -x dnsmasq || true; sleep 1; mkdir -p $(dirname " + pid + ") && : > " + pid)
        machine.succeed(f"test -e {pid} && ! test -s {pid}")
        machine.succeed("systemctl start incus.service")
        machine.succeed("systemctl restart incus-preseed.service")
        machine.wait_until_succeeds(f"test -s {pid} && pgrep -x dnsmasq", timeout=60)

    with subtest("a running dnsmasq's pid file is kept across an incus restart, and DHCP answers"):
        before = machine.succeed(f"cat {pid}")
        since = machine.succeed("date +%s").strip()
        machine.succeed("systemctl restart incus.service")
        machine.succeed("systemctl restart incus-preseed.service")
        # incus rewrites the file itself when it reconfigures the network; what must hold is that the
        # clearing step removed nothing non-empty, and a dnsmasq serves the bridge.
        cleared = machine.succeed(f"journalctl -u incus.service --since @{since} -o cat | grep dnsmasq.pid || true").strip()
        print(f"pid file before: {before.strip()!r}; after: {machine.succeed(f'cat {pid}').strip()!r}; cleared: {cleared!r}")
        assert cleared == "", f"the restart's clearing step removed a live pid file: {cleared}"
        machine.succeed(f"test -s {pid} && pgrep -x dnsmasq")
        machine.succeed("ip link add veth0 type veth peer name veth1 && ip link set veth1 master incusbr0 && ip link set veth1 up && ip link set veth0 up")
        print(machine.succeed("busybox udhcpc -i veth0 -n -q -t 10 -s /bin/true 2>&1"))
  '';
}
