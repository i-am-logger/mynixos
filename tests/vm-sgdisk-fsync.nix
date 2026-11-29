# LD2s (decisions/0280; operating-system-silicon's LD2b proof): sgdisk flushes only its own target.
# Next to a slow disk (dm-delay, writes held 10 s) with 64 MB dirty, stock sgdisk on an image waits
# on that disk through sync() (66 s); patched, it fsyncs its image (~10 ms), and on a block device
# still re-reads the table. A census fails any image tool (sgdisk, parted, sfdisk, mkfs.*, qemu-img)
# that calls sync(). patched = false is the red run.
#
# Heavy (boots a VM, needs /dev/kvm) => `tests` output:
#   nix build .#tests.<sys>.vm-sgdisk-fsync -L
{ nixpkgs, system, patched ? true, ... }:
let
  pkgs = import nixpkgs { inherit system; };
  gpt = if patched then (pkgs.extend (import ../my/system/nixpkgs-fixes/gptfdisk-fsync.nix)).gptfdisk else pkgs.gptfdisk;
in
pkgs.testers.runNixOSTest {
  name = "sgdisk-sync-${if patched then "patched" else "stock"}";
  nodes.machine = { pkgs, ... }: {
    virtualisation.emptyDiskImages = [ 1024 256 ]; # vdb: behind dm-delay (the slow disk); vdc: the target disk
    virtualisation.memorySize = 2048;
    boot.kernelModules = [ "dm_delay" ];
    environment.systemPackages = [ gpt pkgs.strace pkgs.lvm2 pkgs.parted pkgs.util-linux pkgs.e2fsprogs pkgs.dosfstools pkgs.btrfs-progs pkgs.qemu-utils ];
  };
  testScript = ''
    machine.wait_for_unit("multi-user.target")
    # A slow disk: every write to vdb completes 10 s late (reads are not delayed).
    machine.succeed('dmsetup create --noudevsync slow --table "0 $(blockdev --getsz /dev/vdb) delay /dev/vdb 0 0 /dev/vdb 0 10000"')
    machine.succeed("udevadm settle -t 60; dmsetup mknodes slow; test -b /dev/mapper/slow")
    machine.succeed("mkfs.ext4 -q /dev/mapper/slow && mkdir /slow && mount /dev/mapper/slow /slow")
    machine.succeed("sysctl -q -w vm.dirty_ratio=80 vm.dirty_background_ratio=70 vm.dirty_expire_centisecs=360000 vm.dirty_writeback_centisecs=0")

    def dirty(tag):
        machine.succeed(f"dd if=/dev/urandom of=/slow/fill-{tag} bs=1M count=64 status=none")
        kb = int(machine.succeed("awk '/^Dirty:/{print $2}' /proc/meminfo"))
        assert kb > 32000, f"the slow disk is not dirty: {kb} kB"

    def ms(cmd):
        return int(machine.succeed(f"s=$(date +%s%N); {cmd} >/dev/null; e=$(date +%s%N); echo $(( (e-s)/1000000 ))"))

    with subtest("image file: table intact, no wait on the dirty slow disk"):
        dirty("img")
        machine.succeed("truncate -s 64M /root/img.raw")  # as make-disk-image does
        t = ms("sgdisk -o -n 1:2048:+16M -t 1:ef00 /root/img.raw")
        print(f"sgdisk on an image file: {t} ms")
        assert "No problems found" in machine.succeed("sgdisk -v /root/img.raw")
        assert "EF00" in machine.succeed("sgdisk -p /root/img.raw")
        assert t < 5000, f"sgdisk waited {t} ms for the slow disk's writeback (global sync)"

    with subtest("block device: table intact and re-read by the kernel, no wait"):
        dirty("blk")
        t = ms("sgdisk -o -n 1:2048:+16M -t 1:8300 /dev/vdc")
        print(f"sgdisk on /dev/vdc: {t} ms")
        machine.succeed("udevadm settle")
        machine.succeed("test -e /sys/class/block/vdc1")  # BLKRRPART ran: the kernel sees the new partition
        assert "No problems found" in machine.succeed("sgdisk -v /dev/vdc")
        assert t < 5000, f"sgdisk waited {t} ms for the slow disk's writeback (global sync)"

    with subtest("census: no image tool calls a global sync() on an image file"):
        tools = {
          "sgdisk": "sgdisk -o -n 1:2048:+16M /root/c.raw",
          "parted": "parted -s /root/c.raw -- mklabel gpt mkpart p 1MiB 17MiB",
          "sfdisk": "sh -c 'echo ,16M,L | sfdisk -q /root/c.raw'",
          "mkfs.ext4": "mkfs.ext4 -q -F /root/c.raw",
          "mkfs.vfat": "mkfs.vfat /root/c.raw",
          "mkfs.btrfs": "mkfs.btrfs -q -f /root/c.raw",
          "qemu-img": "qemu-img convert -f raw -O qcow2 /root/c.raw /root/c.qcow2",
        }
        bad = []
        for name, cmd in tools.items():
            machine.succeed("rm -f /root/c.raw /root/c.qcow2 && truncate -s 256M /root/c.raw")  # mkfs.btrfs needs ~109 MiB
            ran = machine.succeed(f"if strace -f -qq -e trace=sync -o /root/t-{name} {cmd} >/dev/null 2>&1; then echo ok; else echo failed; fi").strip()
            assert ran == "ok", f"census: {name} did not run on the image, so its trace proves nothing"
            n = int(machine.succeed(f"grep -c 'sync()' /root/t-{name} || true"))
            print(f"census {name}: sync()={n}")
            if n:
                bad.append(name)
        assert not bad, f"global sync() on an image file from: {bad}"
  '';
}
