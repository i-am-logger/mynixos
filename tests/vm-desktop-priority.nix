# LD2e (research/LD1.md): under build load the desktop waited for CPU, because Hyprland, its
# shell and the panes' builds shared one login scope at weight 100 with every build.
# my.performance.desktop gives the login scopes and desktop.slice CPUWeight 10000 and the build
# groups CPUWeight=idle. Two 16-vCPU machines, run one after the other, the same load (64
# stress-ng workers: a release slot and a pane): the desktop stand-in's wakeup latency misses
# p99 1 ms / max 4 ms on today's placement (red) and meets both with the fix, A/A twice (green).
#
# Heavy (boots two 16-vCPU VMs, needs /dev/kvm) => `tests` output:
#   nix build .#tests.<sys>.vm-desktop-priority -L
{ self, inputs, system, nixpkgs, ... }:

let
  pkgs = import nixpkgs {
    inherit system;
    config.allowUnfree = true;
  };
in
pkgs.testers.runNixOSTest {
  name = "vm-desktop-priority";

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
          cores = 16;
          memorySize = 4096;
        };
        environment.systemPackages = [ pkgs.stress-ng pkgs.rt-tests ];
        services.pipewire.enable = true;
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
          performance.desktop = lib.mkIf fixed {
            enable = true;
            allowedCPUs = "0-3";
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

  testScript = ''
    cg = "/sys/fs/cgroup/user.slice/user-1000.slice"
    um = f"{cg}/user@1000.service"
    # Absolute paths: the user manager's PATH has no system packages.
    user = "systemd-run --user --machine=alice@.host --quiet"
    # A login scope stand-in, named like logind's, under alice's user slice.
    # As root: cyclictest exits without it. The weights are the scope's, whoever runs in it.
    scope = "systemd-run --scope --quiet --unit=session-99 --slice=user-1000.slice"

    def latency(m):
        # A fresh 1 kHz cyclictest joins the login scope for 20 s. Its histogram (1 us buckets to
        # 4 ms, then overflows) gives each wakeup's latency: p99 and max, in us.
        m.succeed(f"sh -c 'echo $$ > {cg}/session-99.scope/cgroup.procs && exec ${pkgs.rt-tests}/bin/cyclictest -t1 -i 1000 -D 20 -q -h 4000 --histfile=/tmp/hist'")
        rows, over, top = [], 0, 0
        for line in m.succeed("cat /tmp/hist").splitlines():
            if line.startswith("# Histogram Overflows:"):
                over = int(line.split(":")[1])
            elif line.startswith("# Max Latencies:"):
                top = int(line.split(":")[1])
            elif line and not line.startswith("#"):
                us, n = line.split()[:2]
                rows.append((int(us), int(n)))
        total = sum(n for _, n in rows) + over
        seen, p99 = 0, 4000
        for us, n in rows:
            seen += n
            if seen >= 0.99 * total:
                p99 = us
                break
        return p99, top

    def load(m, pane_in_scope):
        m.wait_for_unit("user@1000.service")
        # 64 CPU workers on 16 vCPUs: 32 in a release slot, 32 in a pane.
        m.succeed(f"{user} --unit=release-slot-B -- ${pkgs.stress-ng}/bin/stress-ng --cpu 32 --timeout 600s")
        if pane_in_scope:
            # Today: the panes' builds share the login scope with the desktop.
            m.succeed(f"{scope} -- sh -c '${pkgs.stress-ng}/bin/stress-ng --cpu 32 --timeout 600s & exec ${pkgs.coreutils}/bin/sleep 600' >/dev/null 2>&1 &")
        else:
            m.succeed(f"{user} --unit=pane --slice=panes.slice -- ${pkgs.stress-ng}/bin/stress-ng --cpu 32 --timeout 600s")
            m.succeed(f"{scope} -- ${pkgs.coreutils}/bin/sleep 600 >/dev/null 2>&1 &")
        m.wait_until_succeeds(f"test -d {cg}/session-99.scope", timeout=60)

    with subtest("red: on today's slices the build load stalls the desktop"):
        load(today, pane_in_scope=True)
        p99, top = latency(today)
        print(f"today: desktop wakeup latency p99 {p99} us, max {top} us")
        assert p99 >= 1000 or top >= 4000, f"today meets the bar (p99 {p99} us, max {top} us): this load doesn't show the stall"
        today.shutdown()

    with subtest("fixed: the groups are where LD2e puts them"):
        load(fixed, pane_in_scope=False)
        fixed.succeed(f"grep -qx 1 {um}/app.slice/release-slot-B.service/cpu.idle")
        fixed.succeed(f"grep -qx 1 {um}/panes.slice/cpu.idle")
        fixed.succeed("grep -qx 1 /sys/fs/cgroup/system.slice/nix-daemon.service/cpu.idle")
        fixed.succeed(f"grep -qx 10000 {cg}/session-99.scope/cpu.weight")
        fixed.succeed(f"grep -qx 0-3 {cg}/session-99.scope/cpuset.cpus.effective")
        fixed.succeed(f"{user} --unit=timed --slice=timing.slice -- ${pkgs.coreutils}/bin/sleep 600")
        fixed.succeed(f"{user} --unit=desk --slice=desktop.slice -- ${pkgs.coreutils}/bin/sleep 600")
        fixed.wait_until_succeeds(f"test -d {um}/timing.slice/timed.service")
        fixed.succeed(f"grep -qx 0 {um}/timing.slice/cpu.idle")
        fixed.succeed(f"grep -qx 10000 {um}/desktop.slice/cpu.weight")
        fixed.succeed(f"grep -qx 0-3 {um}/desktop.slice/cpuset.cpus.effective")
        fixed.succeed("systemctl --user --machine=alice@.host show -p Slice --value pipewire.service | grep -qx desktop.slice")

    with subtest("green: each desktop wakeup under 1 ms at p99 and 4 ms at most, A/A twice"):
        results = [latency(fixed), latency(fixed)]
        print(f"fixed: desktop wakeup latency (p99 us, max us): {results}")
        assert all(p99 < 1000 and top < 4000 for p99, top in results), f"the desktop still waits: {results}"
  '';
}
