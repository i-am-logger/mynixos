# Each herdr pane runs in a scope of its own under panes.slice: a runaway in one
# pane is killed there while the other panes and the login session run on, and
# a pane whose user manager does not answer says so and starts no shell.
#
# herdr runs headless (`herdr server`) from a console login, as it would from a
# desktop session, and is driven through its own pane API.
#
# Heavy (boots a VM, needs /dev/kvm) => `tests` output:
#   nix build .#tests.<sys>.vm-herdr-panes -L
{ self, inputs, system, nixpkgs, ... }:

let
  pkgs = import nixpkgs {
    inherit system;
    config.allowUnfree = true;
  };
in
pkgs.testers.runNixOSTest {
  name = "vm-herdr-panes";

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
    virtualisation.memorySize = 1536;
    # nixpkgs' test instrumentation sets vm.panic_on_oom = mkDefault 2
    # (nixos/modules/testing/test-instrumentation.nix), which panics on any
    # OOM, a cgroup's included. A machine runs with 0: the kernel kills inside
    # the cgroup and the machine runs on, which is what this test asserts.
    boot.kernel.sysctl."vm.panic_on_oom" = 0;

    # A console login stands in for the desktop session herdr runs from.
    services.getty.autologinUser = "alice";

    home-manager = {
      useUserPackages = true;
      backupFileExtension = "backup";
      extraSpecialArgs = { inherit inputs; };
      sharedModules = [{ home.stateVersion = "24.11"; }];
    };
    home-manager.users.alice = { };

    environment.systemPackages = [ pkgs.jq ];

    my = {
      system.enable = true;
      system.hostname = "machine";
      theming.enable = false;
      performance = {
        enable = true;
        panes.budget = "256M";
      };
      users.alice = {
        fullName = "Alice Example";
        description = "Alice Example";
        email = "alice@example.com";
        shell = "bash";
        terminal.enable = true;
        apps.terminal = {
          sysinfo.btop.enable = false;
          visualizers.cava.enable = false;
        };
      };
    };
  };

  testScript = ''
    import json

    def user(command):
        return f"su -l alice -c 'export XDG_RUNTIME_DIR=/run/user/$(id -u alice); {command}'"

    def herdr(args):
        return json.loads(machine.succeed(user(f"herdr {args}")))["result"]

    def panes():
        return [p["pane_id"] for p in herdr("pane list")["panes"]]

    def shell_pid(pane):
        return herdr(f"pane process-info --pane {pane}")["process_info"]["shell_pid"]

    def alive(pid):
        return machine.execute(f"kill -0 {pid}")[0] == 0

    machine.wait_for_unit("multi-user.target")
    machine.wait_for_unit("home-manager-alice.service")
    machine.wait_for_unit("user@1000.service")
    machine.wait_until_succeeds("pgrep -u alice -t tty1 -x bash")
    machine.send_chars("herdr server >/tmp/herdr-server.log 2>&1 &\n")
    machine.wait_until_succeeds(user("herdr pane list"))
    server = machine.succeed("pgrep -u alice -f '^herdr server'").strip()
    assert "session-" in machine.succeed(f"cat /proc/{server}/cgroup"), "herdr is not in the login session"

    with subtest("each pane's shell runs in a scope of its own under panes.slice"):
        # herdr sets each pane's environment; the shell must see its own pane's.
        herdr("workspace create --label panes --env PANE_PROBE=first")
        first = panes()[0]
        herdr(f"pane split {first} --direction right --no-focus --env PANE_PROBE=second")
        both = panes()
        assert len(both) == 2, f"two panes expected: {both}"
        probes = {pane: "first" if pane == first else "second" for pane in both}

        scopes = set()
        for pane in both:
            pid = shell_pid(pane)
            assert machine.succeed(f"cat /proc/{pid}/comm").strip() == "bash", "the pane's process is not the shell"
            cgroup = machine.succeed(f"cat /proc/{pid}/cgroup").strip()
            assert "/user@1000.service/panes.slice/" in cgroup and cgroup.endswith(".scope"), \
                f"pane {pane}'s shell is not in a scope under panes.slice: {cgroup}"
            scopes.add(cgroup)
            scope = cgroup.rsplit("/", 1)[1]
            assert machine.succeed(user(f"systemctl --user show -p SendSIGHUP --value {scope}")).strip() == "yes", \
                f"stopping {scope} would leave its shell to the stop timeout"
            machine.succeed(f"tr '\\0' '\\n' < /proc/{pid}/environ | grep -qx PANE_PROBE={probes[pane]}")
        assert len(scopes) == 2, "two panes share one scope"

    with subtest("a runaway in one pane is killed there, and the rest runs on"):
        runaway, other = both
        runaway_shell, other_shell = shell_pid(runaway), shell_pid(other)
        machine.succeed(user(f"herdr pane run {runaway} \"head -c 400M /dev/zero | tail >/dev/null; echo status-\\$?\""))
        out = machine.succeed(user(f"herdr pane wait-output {runaway} --regex \"status-[0-9]+\" --timeout 60000"))
        assert "status-137" in out, f"the runaway was not killed: {out}"

        slice = "/sys/fs/cgroup/user.slice/user-1000.slice/user@1000.service/panes.slice"
        kills = int(machine.succeed(f"sed -n 's/^oom_kill //p' {slice}/memory.events"))
        assert kills >= 1, "the runaway was not killed by the kernel at panes.slice's limit"
        assert alive(runaway_shell), "the runaway's pane lost its shell"
        assert alive(other_shell), "the other pane's shell was killed"
        assert alive(server), "herdr was killed"

    with subtest("with no user manager a pane says so and starts no shell"):
        machine.succeed("systemctl stop user@1000.service")
        herdr("workspace create --label down")
        pane = [p for p in panes() if p not in both][0]
        machine.succeed(user(f"herdr pane wait-output {pane} --match \"No shell was started\" --timeout 30000"))
        pid = shell_pid(pane)
        assert "herdr-pane" in machine.succeed(f"tr '\\0' ' ' < /proc/{pid}/cmdline"), \
            "the pane's process is not the waiting wrapper"
        machine.fail(f"pgrep -P {pid}")
        assert alive(server), "herdr was killed"
  '';
}
