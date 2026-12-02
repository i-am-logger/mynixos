# AC8: Claude accounts from a private file, keyed account@domain (decisions 0250; security AC7).
# From today's shape (bare folders holding logins) through one run of the boot-time steps:
#   - a moved folder keeps its login byte for byte and stores no old path (its marketplaces'
#     installLocation is rewritten, whole paths only: the cdev10 neighbour isn't touched by cdev1's
#     rule), and the original file is kept in the archive;
#   - a retired account is archived, never deleted;
#   - each active account's projects is a bind of ~/.claude/projects with its source's flags;
#   - adding an account live binds it and leaves the existing binds' mount ids unchanged;
#   - a folder swapped for a symbolic link, and a bare name, are refused;
#   - a live run never renames a bare folder in use, and a FIFO can't hang the root unit;
#   - the addresses never reach the system's files.
# example.com ids only.
#   nix build .#tests.<system>.vm-claude-accounts -L
{ self, inputs, system, nixpkgs, ... }:
let
  pkgs = import nixpkgs { inherit system; config.allowUnfree = true; };
in
pkgs.testers.runNixOSTest {
  name = "vm-claude-accounts";
  node.specialArgs = {
    inherit inputs self pkgs;
    inherit (inputs) disko impermanence vogix hypr-vogix lanzaboote sops-nix;
  };
  nodes.machine = { lib, pkgs, ... }: {
    environment.systemPackages = [ pkgs.jq ]; # the test reads the rewritten JSON
    # Test node only (AC8m): a binds run can be held, after it has parsed the file, on a FIFO the
    # test controls, so a write can land mid-run on purpose.
    systemd.services.claude-accounts-binds-alice.serviceConfig.ExecStartPost =
      "${pkgs.bash}/bin/bash -c 'if [ -p /run/hold-binds ]; then read -r _ < /run/hold-binds; fi'";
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
      users.alice = {
        fullName = "Alice Example";
        description = "Alice Example";
        email = "alice@example.com";
        apps.ai.tools.claude-code = {
          enable = true;
          accountsFile = "/home/alice/claude-accounts";
          accountsMapFile = "/home/alice/claude-accounts-map";
          accountLabelsFile = "/home/alice/claude-account-labels";
        };
      };
    };
  };
  testScript = ''
    h = "/home/alice"
    acc = f"{h}/.claude/accounts"
    import shlex
    MAX_CHECKS = 5  # AC8p: a failing chain may start the check a few times, never without end
    def as_alice(cmd):
        return machine.succeed("su alice -s /bin/sh -c " + shlex.quote(cmd))
    def mount_id(p):
        return machine.succeed(f"findmnt -n -o ID --mountpoint {p}").strip()

    machine.wait_for_unit("multi-user.target")
    # Today's shape: bare folders with a login and a marketplace path that names the folder.
    for bare in ["cdev1", "cdev10"]:
        as_alice(f"mkdir -p {acc}/{bare}/plugins && echo token-{bare} > {acc}/{bare}/.credentials.json"
                 f" && echo '{{\"oauthAccount\":\"{bare}\"}}' > {acc}/{bare}/.claude.json"
                 f" && printf '%s' '{{\"claude-plugins-official\":{{\"installLocation\":\"{acc}/{bare}/plugins/marketplaces/claude-plugins-official\"}}}}'"
                 f" > {acc}/{bare}/plugins/known_marketplaces.json")
    as_alice(f"mkdir -p {acc}/example.com/old && echo token-old > {acc}/example.com/old/.credentials.json")
    # The owner logs in to a new account in its final place before the boot (head, 03:47Z): its
    # domain folder already exists, and the login console has made a non-empty projects folder.
    as_alice(f"install -d -m 0700 {acc}/example.com/pre/projects && echo console > {acc}/example.com/pre/projects/from-login")
    # AC8l: one has its own settings.json (kept, ALERT); pre is `shared` (its own is archived, then linked).
    as_alice(f"echo own > {acc}/cdev1/settings.json && echo presettings > {acc}/example.com/pre/settings.json")
    as_alice(f"printf 'cdev1 one@example.com\\ncdev10 ten@example.com\\n' > {h}/claude-accounts-map")
    as_alice(f"printf 'one@example.com active\\nten@example.com active\\npre@example.com active shared\\nold@example.com retired\\n' > {h}/claude-accounts"
             f" && chmod 600 {h}/claude-accounts")
    before = machine.succeed(f"sha256sum {acc}/cdev1/.credentials.json {acc}/cdev1/.claude.json | cut -d' ' -f1")

    with subtest("one run of the boot-time steps moves, rewrites, retires and binds"):
        # The binds unit pulls in the prepare unit, as at boot (a reboot would lose this test
        # VM's home, which mynixos only keeps with persistence configured).
        machine.succeed("systemctl start claude-accounts-binds-alice.service")
        # The domain folder existed (old, pre); the bare folders were still renamed into it.
        machine.succeed(f"test -d {acc}/example.com/one && test ! -e {acc}/cdev1")
        # A pre-existing, non-empty projects folder is bound over, its content hidden, not lost.
        machine.succeed(f"mountpoint -q {acc}/example.com/pre/projects")
        machine.succeed(f"test ! -e {acc}/example.com/pre/projects/from-login")

        # AC8l: the shared links, absolute, made only where nothing is in the way.
        links = ["CLAUDE.md", "settings.json", "sessions"]
        for n in links:
            assert machine.succeed(f"readlink {acc}/example.com/ten/{n}").strip() == f"{h}/.claude/{n}", f"ten's {n}"
        machine.succeed(f"test ! -L {acc}/example.com/one/settings.json && grep -qx own {acc}/example.com/one/settings.json")
        machine.succeed(f"readlink {acc}/example.com/one/CLAUDE.md")
        alert = machine.succeed("journalctl -u claude-accounts-prepare-alice --no-pager | grep 'ALERT.*one@example.com: left unlinked' || true")
        assert alert.count("ALERT") == 1 and "settings.json" in alert and "sessions" not in alert, f"one's ALERT: {alert}"
        # shared: pre's own settings.json is in the archive byte for byte, and the link is in its place.
        machine.succeed(f"grep -qx presettings {h}/.claude/archive/accounts/*/example.com/pre/settings.json")
        assert machine.succeed(f"readlink {acc}/example.com/pre/settings.json").strip() == f"{h}/.claude/settings.json"
        ten_ids = machine.succeed(f"stat -c %i {acc}/example.com/ten/CLAUDE.md {acc}/example.com/ten/sessions")
        after = machine.succeed(f"sha256sum {acc}/example.com/one/.credentials.json {acc}/example.com/one/.claude.json | cut -d' ' -f1")
        assert after == before, "the moved login files changed"
        old = machine.execute(f"grep -rlF -e '{acc}/cdev1\"' -e '{acc}/cdev1/' {acc} --exclude-dir=projects")[1]
        assert old.strip() == "", f"a moved folder still stores its old path: {old}"
        ten = machine.succeed(f"jq -r '.\"claude-plugins-official\".installLocation' {acc}/example.com/ten/plugins/known_marketplaces.json").strip()
        assert ten == f"{acc}/example.com/ten/plugins/marketplaces/claude-plugins-official", f"the neighbour's path is wrong: {ten}"
        machine.succeed(f"ls {h}/.claude/archive/accounts/*/example.com/one/plugins/known_marketplaces.json")
        machine.succeed(f"test -f {h}/.claude/archive/accounts/*/example.com/old/.credentials.json && test ! -e {acc}/example.com/old")
        # A bind inherits its source mount's flags and is never more permissive (architect and
        # security, AC8): nosuid and nodev are on the bind exactly when they're on the source.
        src = machine.succeed(f"findmnt -n -o OPTIONS --target {h}/.claude/projects").split(",")
        for a in ["one", "ten"]:
            opts = machine.succeed(f"findmnt -n -o OPTIONS --mountpoint {acc}/example.com/{a}/projects").split(",")
            for flag in ["nosuid", "nodev"]:
                assert (flag in opts) == (flag in src), f"{a}'s bind and its source differ on {flag}: {opts} vs {src}"
        if not ("nosuid" in src and "nodev" in src):
            machine.succeed("journalctl -u claude-accounts-binds-alice --no-pager | grep -q 'ALERT.*lacks nosuid or nodev'")

    with subtest("adding an account is live and leaves the existing binds alone"):
        ids = {a: mount_id(f"{acc}/example.com/{a}/projects") for a in ["one", "ten"]}
        as_alice(f"echo 'new@example.com active' >> {h}/claude-accounts")
        machine.wait_until_succeeds(f"mountpoint -q {acc}/example.com/new/projects", timeout=60)
        for a, i in ids.items():
            assert mount_id(f"{acc}/example.com/{a}/projects") == i, f"{a}'s bind was remounted"
        # A rerun leaves correct links exactly as they were (AC8l).
        assert machine.succeed(f"stat -c %i {acc}/example.com/ten/CLAUDE.md {acc}/example.com/ten/sessions") == ten_ids

    with subtest("a symbolic link and a bare name are refused"):
        as_alice(f"mkdir -p {acc}/example.com/evil && ln -s /etc {acc}/example.com/evil/projects")
        as_alice(f"printf 'evil@example.com active\\ncdev3 active\\n' >> {h}/claude-accounts")
        machine.wait_until_succeeds("journalctl -u claude-accounts-binds-alice --no-pager | grep -q 'ALERT.*evil@example.com'", timeout=60)
        machine.succeed("journalctl -u claude-accounts-prepare-alice -u claude-accounts-binds-alice --no-pager | grep -q 'ALERT.*not a valid'")
        machine.fail("findmnt -n --mountpoint /etc -o SOURCE | grep -q claude")
        machine.fail(f"test -e {acc}/cdev3")

    with subtest("a live run never renames a bare folder whose projects is mounted (security AC8 #1)"):
        as_alice(f"mkdir -p {acc}/cdev2/projects")
        machine.succeed(f"mount --bind {h}/.claude/projects {acc}/cdev2/projects")
        as_alice(f"echo 'cdev2 two@example.com' >> {h}/claude-accounts-map")
        machine.succeed("systemctl restart claude-accounts-prepare-alice.service")
        machine.succeed(f"mountpoint -q {acc}/cdev2/projects && test ! -e {acc}/example.com/two")
        machine.succeed("journalctl -u claude-accounts-prepare-alice --no-pager | grep -q 'ALERT.*cdev2 is in use'")

    with subtest("a FIFO at the accounts file can't hang the root unit (security AC8 #2)"):
        # The earlier cases' writes fire the path unit fast enough to hit prepare's start limit, and
        # binds then fails on the dependency without the helper ever running: reset both first.
        machine.succeed("systemctl reset-failed claude-accounts-prepare-alice.service claude-accounts-binds-alice.service")
        alerts = lambda: int(machine.succeed("journalctl -u claude-accounts-binds-alice --no-pager | grep -c 'not a 0600 regular file' || true").strip())
        before = alerts()
        as_alice(f"mv {h}/claude-accounts {h}/claude-accounts.real && mkfifo -m 600 {h}/claude-accounts")
        # The helper itself must refuse the FIFO at once: 124 is timeout(1) killing a start that hung.
        status, _ = machine.execute("timeout 20 systemctl start claude-accounts-binds-alice.service")
        assert status not in (0, 124), f"the root unit hung or passed on a FIFO (exit {status})"
        assert alerts() > before, "the helper didn't run and refuse the FIFO"
        as_alice(f"rm {h}/claude-accounts && mv {h}/claude-accounts.real {h}/claude-accounts")

    with subtest("a write landing during a run is bound by exactly one re-run, with no ALERT (AC8m)"):
        machine.succeed("systemctl reset-failed")
        reruns = lambda: int(machine.succeed("journalctl -u claude-accounts-check-alice --no-pager -o cat | grep -c 'changed during the run' || true").strip())
        before = reruns()
        machine.succeed("mkfifo /run/hold-binds && systemctl start --no-block claude-accounts-binds-alice.service")
        machine.wait_until_succeeds("pgrep -f '[h]old-binds'", timeout=30)
        as_alice(f"echo 'mid@example.com active' >> {h}/claude-accounts")
        machine.succeed("echo go > /run/hold-binds && rm /run/hold-binds")
        machine.wait_until_succeeds(f"mountpoint -q {acc}/example.com/mid/projects", timeout=60)
        assert reruns() == before + 1, f"re-runs: {reruns() - before}, not exactly one"
        machine.fail("journalctl -u claude-accounts-check-alice --no-pager | grep 'ALERT.*mid@example.com'")

    with subtest("a folder that can never be made: exactly 3 re-runs, then one ALERT; the rest bound (AC8n)"):
        machine.succeed("systemctl reset-failed")
        incomplete = lambda: int(machine.succeed("journalctl -u claude-accounts-check-alice --no-pager -o cat | grep -c \"folder isn't made yet; running it again\" || true").strip())
        before = incomplete()
        # A root-owned domain folder: the user step can't make x's folder, so it stays missing (ENOENT).
        machine.succeed(f"install -d -o root -m 0755 {acc}/blocked.example.com")
        as_alice(f"echo 'x@blocked.example.com active' >> {h}/claude-accounts")
        machine.wait_until_succeeds("journalctl -u claude-accounts-check-alice --no-pager | grep -q 'ALERT.*not bound:.*x@blocked.example.com'", timeout=60)
        assert incomplete() - before == 3, f"re-runs for the missing folder: {incomplete() - before}, not 3"
        machine.succeed(f"mountpoint -q {acc}/example.com/one/projects && mountpoint -q {acc}/example.com/mid/projects")
        failed = machine.succeed("systemctl list-units --failed --plain --no-legend | grep claude || true")
        assert failed.strip() == "", f"a claude unit failed: {failed}"
        as_alice(f"sed -i '/x@blocked.example.com/d' {h}/claude-accounts")

    with subtest("20 rapid adds are all bound, the watcher stays up, one bad entry gets one ALERT (AC8m)"):
        machine.succeed("systemctl reset-failed")
        for i in range(20):
            as_alice(f"echo 'n{i}@example.com active' >> {h}/claude-accounts")
        for i in range(20):
            machine.wait_until_succeeds(f"mountpoint -q {acc}/example.com/n{i}/projects", timeout=60)
        machine.succeed("systemctl is-active claude-accounts-alice.path")
        # The watcher keeps a deliberate, generous trigger limit and reports if it ever trips.
        path = machine.succeed("systemctl show -p TriggerLimitBurst -p OnFailure claude-accounts-alice.path")
        assert "TriggerLimitBurst=200" in path and "claude-accounts-check-alice.service" in path, path
        machine.wait_until_succeeds("! systemctl is-active -q claude-accounts-binds-alice.service claude-accounts-check-alice.service", timeout=30)
        failed = machine.succeed("systemctl list-units --failed --plain --no-legend | grep claude || true")
        assert failed.strip() == "", f"a claude unit failed: {failed}"
        inv = machine.succeed("systemctl show -p InvocationID --value claude-accounts-check-alice.service").strip()
        out = machine.succeed(f"journalctl _SYSTEMD_INVOCATION_ID={inv} --no-pager -o cat")
        alerts = [l for l in out.splitlines() if "ALERT" in l]
        assert sum("evil@example.com" in l for l in alerts) == 1, f"the bad entry's ALERT: {alerts}"
        assert not any("@example.com" in l and "evil" not in l for l in alerts), f"a good account ALERTed: {alerts}"

    with subtest("a login of another account, in a folder or in ~/.claude, is ALERTed without its address (owner, 0250)"):
        machine.succeed("systemctl reset-failed")
        login = lambda path, addr: as_alice(f"printf '%s' '{{\"oauthAccount\":{{\"emailAddress\":\"{addr}\"}}}}' > {path}")
        # Another organisation, with a dot and a plus before the @ (security #8).
        login(f"{acc}/example.com/ten/.claude.json", "t.en+x@other.example.org")
        # A neighbour of the same organisation (the architect's call).
        login(f"{acc}/example.com/one/.claude.json", "ten@example.com")
        # The plain ~/.claude account, checked against the label map's home line.
        as_alice(f"printf 'home alice@example.com\\n' > {h}/claude-account-labels && chmod 600 {h}/claude-account-labels")
        login(f"{h}/.claude.json", "bob@example.com")
        # A folder with its own login stays silent.
        login(f"{acc}/example.com/new/.claude.json", "new@example.com")
        machine.succeed("systemctl start claude-accounts-binds-alice.service")
        check_log = lambda: machine.succeed("journalctl -u claude-accounts-check-alice --no-pager -o cat")
        machine.wait_until_succeeds("journalctl -u claude-accounts-check-alice --no-pager | grep -q 'ALERT.*ten@example: its folder holds another account.s login'", timeout=30)
        out = check_log()
        assert "one@example: its folder holds another account's login" in out, out
        assert "~/.claude holds another account's login" in out, out
        assert "new@example: its folder holds" not in out, out
        for addr in ["t.en+x@other.example.org", "other.example.org", "bob@example.com"]:
            machine.fail(f"journalctl --no-pager | grep -qF '{addr}'")

    with subtest("prepare failing before binds ever ran settles, not loops (AC8p)"):
        # As at a boot where binds hasn't run yet: no state folder. A plain file where the accounts
        # folder should be makes prepare fail.
        machine.succeed("systemctl reset-failed && rm -rf /run/claude-account-binds")
        as_alice(f"mv {acc} {h}/.claude/accounts.real && touch {acc}")
        starts = lambda: int(machine.succeed("journalctl -u claude-accounts-check-alice --no-pager -o cat | grep -c '^Starting' || true").strip())
        before = starts()
        machine.succeed("systemctl start --no-block claude-accounts-prepare-alice.service")
        machine.sleep(10)
        first = starts() - before
        machine.sleep(5)
        assert starts() - before == first and first <= MAX_CHECKS, f"the check keeps starting: {first}, then {starts() - before}"
        machine.succeed("journalctl -u claude-accounts-check-alice --no-pager | grep -q ALERT")
        machine.succeed("stat -c %a /run/claude-account-binds | grep -qx 700")
        as_alice(f"rm {acc} && mv {h}/.claude/accounts.real {acc}")

    with subtest("the addresses never reach the system's files"):
        machine.fail("grep -rqs 'one@example.com' /etc /run/current-system/etc")
  '';
}
