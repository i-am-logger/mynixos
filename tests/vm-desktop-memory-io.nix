# LD2d (research/LD1.md): the desktop's memory and the slow disk. Two machines in turn, one with
# today's settings and one with LD2d's: a throttled btrfs disk (like the host's ~/data) and a fast one.
# Memory: a 300 MB desktop stand-in in a login scope while a pane hogs memory over zram; today it's
# swapped out, with my.performance.desktop it keeps its memory and never swaps. IO: a bulk write
# to the slow disk; today its backlog fills the system's shared dirty limit, with writebackLimits
# its own limit holds it and a write to the fast disk isn't held up. Build dir: a sandboxed build
# runs in /nix/var/nix/builds, on the store's disk.
#
# Heavy (boots two VMs, needs /dev/kvm) => `tests` output:
#   nix build .#tests.<sys>.vm-desktop-memory-io -L
{ self, inputs, system, nixpkgs, ... }:

let
  pkgs = import nixpkgs {
    inherit system;
    config.allowUnfree = true;
  };
in
pkgs.testers.runNixOSTest {
  name = "vm-desktop-memory-io";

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
      uuid = "5d1e5d1e-0000-4000-8000-00000000d15c";
      mk = fixed: { lib, ... }: {
        imports = [
          self.nixosModules.default
          inputs.home-manager.nixosModules.home-manager
          inputs.sops-nix.nixosModules.sops
        ];

        boot.loader.grub.enable = false;
        system.stateVersion = "24.11";
        networking.hostName = lib.mkForce "machine";
        virtualisation = {
          cores = 4;
          memorySize = 2048;
          emptyDiskImages = [
            # vdb: the slow disk (4 MiB/s of writes), btrfs like the host's ~/data.
            { size = 2048; driveConfig.driveExtraOpts."throttling.bps-write" = "4194304"; }
            # vdc: a fast disk.
            { size = 1024; }
          ];
          fileSystems."/slow" = {
            device = "/dev/disk/by-uuid/${uuid}";
            fsType = "btrfs";
            options = [ "noauto" "nofail" ];
          };
        };
        zramSwap.memoryPercent = lib.mkForce 50;
        environment.systemPackages = [ pkgs.stress-ng pkgs.btrfs-progs ];
        system.extraDependencies = [ pkgs.pkgsStatic.busybox ];
        nix.settings.substituters = lib.mkForce [ ];
        users.users.alice.linger = true;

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
          performance = {
            enable = true;
            # Protection scaled to a 2 GiB VM: the defaults (1 GiB per group, carried by the
            # ancestors) would protect all of it, and the OOM killer would take the test's shell.
            desktop = {
              enable = fixed;
              memoryMinimumMebibytes = 384;
              memoryLowMebibytes = 512;
            };
            writebackLimits = lib.mkIf fixed [{ filesystemUuid = uuid; maxMebibytes = 16; }];
          };
          users.alice = {
            fullName = "Alice Example";
            description = "Alice Example";
            email = "alice@example.com";
          };
        };
      };
    in
    {
      today = mk false;
      fixed = mk true;
    };

  testScript =
    let
      uuid = "5d1e5d1e-0000-4000-8000-00000000d15c";
      busybox = "${pkgs.pkgsStatic.busybox}";
      drv = pkgs.writeText "pwd-build.nix" ''
        derivation {
          name = "pwd-build";
          system = "${system}";
          builder = "''${builtins.storePath "${busybox}"}/bin/sh";
          args = [ "-c" "''${builtins.storePath "${busybox}"}/bin/sleep 6 && echo built > $out" ];
        }
      '';
    in
    ''
      import time

      cg = "/sys/fs/cgroup/user.slice/user-1000.slice"
      user = "systemd-run --user --machine=alice@.host --quiet"

      def mib(m, path):
          return int(m.succeed(f"cat {path}").strip()) // 1048576

      def memory(m):
          m.wait_for_unit("user@1000.service")
          # The desktop stand-in: 300 MB touched once, then idle, like a compositor's cold pages.
          m.succeed("systemd-run --scope --quiet --unit=session-99 --slice=user-1000.slice -- ${pkgs.stress-ng}/bin/stress-ng --vm 1 --vm-bytes 300M --vm-hang 0 >/dev/null 2>&1 &")
          m.wait_until_succeeds(f"test $(cat {cg}/session-99.scope/memory.current) -gt 250000000", timeout=60)
          m.succeed(f"{user} --wait --unit=pane --slice=panes.slice -- ${pkgs.stress-ng}/bin/stress-ng --vm 2 --vm-bytes 1700M --vm-keep --timeout 40s || true")
          return mib(m, f"{cg}/session-99.scope/memory.swap.current"), mib(m, f"{cg}/session-99.scope/memory.current")

      def io(m):
          m.succeed("mkfs.btrfs -q -f -U ${uuid} /dev/vdb && udevadm settle && systemctl start slow.mount")
          m.succeed("mkfs.ext4 -q /dev/vdc && mkdir -p /fast && mount /dev/vdc /fast")
          print(m.succeed("cat /sys/block/vdb/queue/scheduler; cat /proc/sys/vm/dirty_ratio /proc/sys/vm/dirty_background_ratio"))
          m.succeed("dd if=/dev/zero of=/slow/fill bs=1M count=600 status=none >/dev/null 2>&1 &")
          time.sleep(15)
          peak = 0
          for _ in range(10):
              kb = m.succeed("awk '/^(Dirty|Writeback):/{s+=$2} END{print s}' /proc/meminfo")
              peak = max(peak, int(kb) // 1024)
              time.sleep(1)
          t0 = time.monotonic()
          m.succeed("dd if=/dev/zero of=/fast/x bs=1M count=100 status=none")
          return peak, time.monotonic() - t0

      with subtest("red: today the desktop's memory is swapped and the slow disk's backlog fills the shared limit"):
          swap, resident = memory(today)
          print(f"today: desktop swapped {swap} MiB, resident {resident} MiB")
          peak, fast = io(today)
          print(f"today: Dirty+Writeback peak {peak} MiB beside the slow write; 100 MiB to the fast disk took {fast:.1f} s")
          assert swap > 50, f"today's desktop wasn't swapped ({swap} MiB): the pressure doesn't show the cause"
          assert peak >= 100, f"today's slow backlog peaked at {peak} MiB: it doesn't fill the shared limit"
          today.shutdown()

      with subtest("green: the desktop keeps its memory and never swaps"):
          swap, resident = memory(fixed)
          print(f"fixed: desktop swapped {swap} MiB, resident {resident} MiB")
          assert swap == 0 and resident >= 250, f"the desktop was reclaimed: swap {swap} MiB, resident {resident} MiB"

      with subtest("green: the slow disk's own limit holds its backlog, and the fast disk isn't held up"):
          peak, fast = io(fixed)
          print(f"fixed: Dirty+Writeback peak {peak} MiB beside the slow write; 100 MiB to the fast disk took {fast:.1f} s")
          fixed.succeed("systemctl is-active writeback-limit-slow.service")
          print(fixed.succeed("journalctl -u writeback-limit-slow.service -o cat | grep writeback-limit:"))
          assert peak <= 40, f"the slow disk's backlog reached {peak} MiB past its 16 MiB limit"
          assert fast < 3, f"a write to the fast disk took {fast:.1f} s"

      with subtest("green: Nix builds in its own build dir on the store's disk"):
          fixed.succeed("cp ${drv} /root/pwd-build.nix")
          # Inside the sandbox the dir is always /build; from outside it's under build-dir.
          fixed.succeed("nix-build --no-out-link /root/pwd-build.nix >/root/build.log 2>&1 &")
          fixed.wait_until_succeeds("ls /nix/var/nix/builds | grep -q .", timeout=30)
          print("build dir: " + fixed.succeed("ls /nix/var/nix/builds"))
          fixed.wait_until_succeeds("grep -q /nix/store /root/build.log", timeout=60)
    '';
}
