# LD2b: the lock checks that gate the owner's move to LD2e's generation, on the rig from vogix's
# desktop-hyprland.nix: Hyprland on a software-rendered virtio-gpu, started by greetd as on the
# hosts, with the vogix desktop and input engine, and LD2e on, under its 64-worker build load.
# Keys go through QEMU's keyboard, which vogix input grabs and re-emits. (a) A wrong password
# keeps the session locked, and the password unlocks it. (b) A switch while locked (F4t) leaves
# vogix-desktop running and the session locked, and the password still unlocks.
#
# Heavy (boots a 16-vCPU VM, needs /dev/kvm) => `tests` output:
#   nix build .#tests.<sys>.vm-desktop-lock -L
{ self, inputs, system, nixpkgs, ... }:

let
  pkgs = import nixpkgs {
    inherit system;
    config.allowUnfree = true;
  };
in
pkgs.testers.runNixOSTest {
  name = "vm-desktop-lock";

  # Mirrors lib/mkSystem.nix WITHOUT pkgs (see harness notes above).
  node.specialArgs = {
    inherit inputs self;
    inherit (inputs)
      disko
      impermanence
      vogix
      hypr-vogix
      lanzaboote
      sops-nix
      ;
  };
  node.pkgsReadOnly = false;

  nodes.machine = { lib, ... }: {
    imports = [
      self.nixosModules.default
      inputs.home-manager.nixosModules.home-manager
      inputs.sops-nix.nixosModules.sops
    ];

    nixpkgs.hostPlatform = system;

    boot.loader.grub.enable = false;
    system.stateVersion = "24.11";
    networking.hostName = lib.mkForce "vmlock";

    # vogix's rig (desktop-hyprland.nix): Hyprland on a software-rendered virtio-gpu, 16 vCPUs here
    # for LD2's build load.
    virtualisation = {
      memorySize = 8192;
      cores = 16;
      qemu.options = [ "-vga none" "-device virtio-gpu-pci,xres=1280,yres=800" ];
    };

    environment.systemPackages = [ pkgs.jq ];
    # The session's environment for commands run as dana, as vogix's rig reads it.
    environment.etc."desktop-session.sh".text = ''
      export XDG_RUNTIME_DIR=/run/user/$(id -u)
      export DBUS_SESSION_BUS_ADDRESS=unix:path=$XDG_RUNTIME_DIR/bus
      eval "$(systemctl --user show-environment \
        | grep -E '^(WAYLAND_DISPLAY|HYPRLAND_INSTANCE_SIGNATURE|XDG_CURRENT_DESKTOP|XDG_SESSION_TYPE)=' \
        | sed 's/^/export /')"
    '';

    home-manager = {
      useUserPackages = true;
      backupFileExtension = "backup";
      extraSpecialArgs = { inherit inputs; };
      sharedModules = [{ home.stateVersion = "24.11"; }];
    };

    my = {
      system.enable = true;
      system.hostname = "vmlock";
      performance.desktop.enable = true;
      theming = {
        enable = true;
        vogix.enable = true;
      };
      environment.login = {
        backend = "greetd";
        look = "stock";
      };
      users.dana = {
        fullName = "Dana Example";
        description = "Dana Example";
        email = "dana@example.com";
        graphical.enable = true;
        apps = {
          graphical = {
            windowManagers.hyprland.configType = "lua";
            # HX1: helix's home-manager config is clobbered at a switch (the file is rewritten at
            # runtime), which failed F4t's switch with exit 4. Off here, so (b) tests the lock.
            editors.helix.enable = false;
          };
          terminal = {
            sysinfo.btop.enable = false;
            visualizers.cava.enable = false;
          };
        };
      };
    };

    home-manager.users.dana.programs.vogix.appearance.prebuiltThemes = [ "yoga" ];
    users.users.dana.initialPassword = "vogix-test";
    # greetd starts the session as on the hosts, past the greeter, as vogix's rig does:
    # my.environment.login.autologin sets services.displayManager.autoLogin, which greetd ignores.
    services.greetd.settings.initial_session = {
      command = "start-hyprland";
      user = "dana";
    };

    # F4t's deploy, as vogix's rig makes it: it changes the shell's unit (ExecStart).
    specialisation.switched.configuration.home-manager.users.dana.programs.vogix.desktop.detailedLogs =
      lib.mkForce true;
  };

  testScript = ''
    import shlex, time

    PASSWORD = "vogix-test"
    user_units = "systemd-run --user --machine=dana@.host --quiet"

    def user(cmd):
        return "su - dana -c " + shlex.quote(". /etc/desktop-session.sh; " + cmd)

    def attempt(cmd):
        return machine.execute(user(cmd + " 2>&1"))[1].strip()

    def poll(cmd, ok, timeout, what):
        deadline = time.monotonic() + timeout
        while True:
            last = attempt(cmd)
            if ok(last):
                return last
            if time.monotonic() > deadline:
                raise Exception(f"{what}: not within {timeout} s (last `{cmd}`: {last!r})")
            time.sleep(0.2)

    def lock():
        machine.succeed(user("vogix desktop lock"))
        poll("vogix desktop lock status", lambda o: o == "secure", 15, "session locked")

    def unlock():
        machine.send_chars(PASSWORD + "\n")
        poll("vogix desktop lock status", lambda o: o == "unlocked", 20, "session unlocked")
        poll("hyprctl locked", lambda o: o == "false", 10, "Hyprland reports the session unlocked")

    def shell_pid():
        return attempt("systemctl --user show vogix-desktop.service -p MainPID --value")

    machine.wait_for_unit("multi-user.target")
    machine.wait_until_succeeds(user("hyprctl -j monitors | jq -e 'length > 0'"), timeout=180)
    poll("vogix desktop status", lambda o: "shell: running" in o, 180, "shell answers")

    with subtest("Hyprland runs in a login scope at LD2e's weight"):
        cg = machine.succeed("cut -d: -f3 /proc/$(pgrep -x Hyprland | head -1)/cgroup").strip()
        print(f"Hyprland's cgroup: {cg}")
        assert "/session-" in cg and cg.endswith(".scope"), f"Hyprland is not in a login scope: {cg}"
        machine.succeed(f"grep -qx 10000 /sys/fs/cgroup{cg}/cpu.weight")

    # LD2's load: 64 CPU workers on 16 vCPUs, in a release slot and a pane.
    machine.succeed(f"{user_units} --unit=release-slot-B -- ${pkgs.stress-ng}/bin/stress-ng --cpu 32 --timeout 900s")
    machine.succeed(f"{user_units} --unit=pane --slice=panes.slice -- ${pkgs.stress-ng}/bin/stress-ng --cpu 32 --timeout 900s")
    machine.wait_until_succeeds("systemctl --user --machine=dana@.host is-active release-slot-B.service pane.service", timeout=30)

    with subtest("(a) under load: a wrong password stays locked, the password unlocks"):
        lock()
        machine.send_chars("not-the-password\n")
        time.sleep(3)
        assert attempt("vogix desktop lock status") in ("locked", "secure"), "a wrong password unlocked the session"
        assert attempt("hyprctl locked") == "true", "Hyprland dropped the lock on a wrong password"
        unlock()

    with subtest("(b) under load: a switch while locked keeps the shell, and the password unlocks"):
        before = shell_pid()
        lock()
        status, out = machine.execute("/run/current-system/specialisation/switched/bin/switch-to-configuration test")
        assert status == 0, f"switch-to-configuration test exited {status}: {out[-400:]}"
        time.sleep(5)
        assert shell_pid() == before, "a switch while locked restarted the shell"
        assert attempt("vogix desktop lock status") in ("locked", "secure"), "the session lost its lock"
        unlock()
  '';
}
