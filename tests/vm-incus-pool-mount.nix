# IN1e: incus's default pool under /var/lib/incus-pool, which is a mount on ads-dev1 (an impermanence
# bind on btrfs). mynixos made the pool's source early with a tmpfiles `v` rule: under a mount that
# comes up late it landed on the root beneath (hidden), and on a fresh btrfs pool the preseed then
# failed ("File exists"), since incus's btrfs driver creates the subvolume itself. Two machines: a
# dir pool whose root binds 60 s late, and a fresh btrfs pool. Each must end with the pool created
# by the preseed, its source on the mount.
#
# Heavy (boots two VMs, needs /dev/kvm) => `tests` output:
#   nix build .#tests.<sys>.vm-incus-pool-mount -L
{ self, inputs, system, nixpkgs, ... }:

let
  pkgs = import nixpkgs {
    inherit system;
    config.allowUnfree = true;
  };
in
pkgs.testers.runNixOSTest {
  name = "vm-incus-pool-mount";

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
      mk = driver: extra: { lib, ... }: {
        imports = [
          self.nixosModules.default
          inputs.home-manager.nixosModules.home-manager
          inputs.sops-nix.nixosModules.sops
          extra
        ];
        boot.loader.grub.enable = false;
        system.stateVersion = "24.11";
        networking.hostName = lib.mkForce "machine";
        virtualisation.memorySize = 2048;
        environment.systemPackages = [ pkgs.btrfs-progs ];
        # The pool's root comes up 60 s late, after a slow unit (outside local-fs.target, nofail).
        systemd.services.late-pool-source = {
          serviceConfig = { Type = "oneshot"; RemainAfterExit = true; };
          script = "sleep 60; mkdir -p /late/pool";
        };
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
            storage = driver;
          };
        };
      };
    in
    {
      # A dir pool whose root is a late bind.
      late = mk "dir" {
        virtualisation.fileSystems."/var/lib/incus-pool" = {
          device = "/late/pool";
          fsType = "none";
          options = [ "bind" "nofail" "x-systemd.requires=late-pool-source.service" "x-systemd.after=late-pool-source.service" ];
        };
      };
      # A fresh btrfs pool on its own btrfs disk, as on ads-dev1, mounted late too.
      btrfs = mk "btrfs" {
        virtualisation.emptyDiskImages = [{ size = 2048; driveConfig.deviceExtraOpts.serial = "incus-pool"; }];
        virtualisation.fileSystems."/var/lib/incus-pool" = {
          device = "/dev/disk/by-id/virtio-incus-pool";
          fsType = "btrfs";
          autoFormat = true;
          options = [ "nofail" "x-systemd.requires=late-pool-source.service" "x-systemd.after=late-pool-source.service" ];
        };
      };
    };

  testScript = ''
    def pool_on_mount(m, what):
        m.wait_for_unit("var-lib-incus\\x2dpool.mount")
        m.wait_for_unit("incus-preseed.service")
        print(m.succeed("ls -la /var/lib/incus-pool; incus storage show default; journalctl -u incus-preseed -o cat | tail -3"))
        # Logged, never failing: the test shell stops on a failed command.
        print(m.execute("findmnt -T /var/lib/incus-pool/default; stat -f -c %T /var/lib/incus-pool/default; btrfs subvolume show /var/lib/incus-pool/default 2>&1 | head -3")[1])
        m.succeed("test -d /var/lib/incus-pool/default")
        target = m.succeed("findmnt -n -o TARGET -T /var/lib/incus-pool/default").strip()
        assert target == "/var/lib/incus-pool", f"{what}: the pool's source isn't on the mount ({target})"
        m.succeed("incus storage info default >/dev/null")

    # Both machines run whatever the first gives, so one boot names both failures.
    failures = []
    for m, what in [(late, "dir pool, late bind"), (btrfs, "fresh btrfs pool, mounted late")]:
        with subtest(f"{what}: the preseed creates the pool, its source on the mount"):
            try:
                pool_on_mount(m, what)
            except Exception as e:
                print(f"FAILED {what}: {e}")
                failures.append(what)
            m.shutdown()
    assert not failures, f"the pool's source isn't on the mount: {failures}"
  '';
}
