# RD8 (.build/myoslabs-architect/rd7/connected-by-update.md): every machine connected by its configuration
# alone. Five VMs: controlts (headscale standing in for Tailscale SaaS), yoga (on Tailscale; mynixos's
# headscale on its tailnet address with headscale-enroll, and a host), the seed, and two more hosts. Each
# runs Tailscale on tailscale0 and my.network.tailnet.side; the hosts run alice's radicle node with
# identity.generate, cops in `seed`, the seed as their only `connect`, through the side tailnet's proxy.
# The one hand step of the real flow, cops' first `rad init --public`, is the test's own (on the seed).
# Assertions: (1) all four side instances run beside Tailscale; (2) all four enrolled with no hand step;
# (3) each host made its own key, alias alice@<host>; (4) cops replicates to all three hosts; (5) our
# seed only: config.json is the store config again, `connect` holds only the seed, and over 60 s no
# dial goes anywhere else. red = true disables the pin, so rad auth's public seeds stay: (5) fails.
#
# Heavy (boots five VMs, needs /dev/kvm) => `tests` output:
#   nix build .#tests.<sys>.vm-fleet-connected -L
{ self, inputs, system, nixpkgs, red ? false, ... }:

let
  pkgs = import nixpkgs {
    inherit system;
    config = {
      allowUnfree = true;
      permittedInsecurePackages = [ "radicle-node-1.10.3" ];
    };
  };
  inherit (pkgs) lib;

  seedNid = "z6MksBiZz5A2o7vh5WA2uiPsTN4a76PDEBnPwuQc1RjbQZt5";
  # cops' RID: radicle derives it from the identity document alone (the seed key, the name, the
  # default branch), so the test knows it before the seed's `rad init`, which checks it.
  copsRid = "rad:zEoNPL5NbzP7zg4AwnDYK2A4rons";
  # yoga joins Tailscale first, then enrols first on the side, then the seed: their addresses.
  yogaTs = "100.64.0.1";
  seedSide = "100.127.250.2";
  hosts = [ "yoga" "seed" "hosta" "hostb" ];

  cert = pkgs.runCommand "fleet-test-cert" { buildInputs = [ pkgs.openssl ]; } ''
    openssl req -x509 -newkey rsa:2048 -sha256 -days 365 -nodes -out cert.pem -keyout key.pem \
      -subj '/CN=controlts' -addext "subjectAltName=DNS:controlts"
    mkdir -p $out && cp key.pem cert.pem $out
  '';

  # A fleet machine: mynixos, Tailscale on tailscale0, the side tailnet, and (hosts) alice's node.
  machine = { name, radicle ? true, extra ? { } }: { lib, ... }: {
    imports = [
      self.nixosModules.default
      inputs.home-manager.nixosModules.home-manager
      inputs.sops-nix.nixosModules.sops
      extra
    ];
    boot.loader.grub.enable = false;
    system.stateVersion = "24.11";
    networking.hostName = lib.mkForce name;
    networking.firewall.checkReversePath = "loose";
    virtualisation.memorySize = 1536;
    security.pki.certificateFiles = [ "${cert}/cert.pem" ];
    services.tailscale = { enable = true; openFirewall = true; };
    environment.systemPackages = [ pkgs.jq pkgs.iproute2 pkgs.tailscale pkgs.radicle-node pkgs.git ];
    users.users.alice.linger = true;
    home-manager = {
      useUserPackages = true;
      backupFileExtension = "backup";
      extraSpecialArgs = { inherit inputs; };
      sharedModules = [{ home.stateVersion = "24.11"; }];
    };
    # The red run: no pin, so config.json keeps what rad auth wrote.
    home-manager.users.alice.systemd.user.services.radicle-config-pin.Service.ExecStart =
      lib.mkIf red (lib.mkForce "${pkgs.coreutils}/bin/true");
    my = {
      system.enable = true;
      system.hostname = name;
      theming.enable = false;
      network.tailnet.side = {
        enable = true;
        loginServer = "http://${yogaTs}:8080";
        enroll.host = yogaTs;
      };
      users.alice = {
        fullName = "Alice Example";
        description = "Alice Example";
        email = "alice@example.com";
        apps.dev.tools.radicle = lib.mkIf radicle {
          enable = true;
          node = {
            enable = true;
            identity.generate = true;
            connect = [ "${seedNid}@${seedSide}:8776" ];
            proxy = "127.0.0.1:1055";
            seed = [{ rid = copsRid; }];
            follow.seed = seedNid;
          };
        };
      };
    };
  };
in
pkgs.testers.runNixOSTest {
  name = "vm-fleet-connected" + lib.optionalString red "-red";

  node.specialArgs = {
    inherit inputs self;
    inherit (inputs) disko impermanence vogix hypr-vogix lanzaboote sops-nix;
  };
  node.pkgsReadOnly = false;

  nodes = {
    controlts = _: {
      services = {
        headscale = {
          enable = true;
          port = 8080;
          settings = {
            server_url = "https://controlts";
            prefixes = { v4 = "100.64.0.0/24"; v6 = "fd7a:115c:a1e0:64::/64"; allocation = "sequential"; };
            derp = { server = { enabled = true; region_id = 999; stun_listen_addr = "0.0.0.0:3478"; }; urls = [ ]; };
            dns = { magic_dns = true; base_domain = "ts.test"; override_local_dns = false; };
          };
        };
        nginx = {
          enable = true;
          virtualHosts.controlts = {
            addSSL = true;
            sslCertificate = "${cert}/cert.pem";
            sslCertificateKey = "${cert}/key.pem";
            locations."/" = { proxyPass = "http://127.0.0.1:8080"; proxyWebsockets = true; };
          };
        };
      };
      networking.firewall = { allowedTCPPorts = [ 80 443 ]; allowedUDPPorts = [ 3478 ]; };
      environment.systemPackages = [ pkgs.headscale ];
    };

    yoga = machine {
      name = "yoga";
      extra.my.network.headscale = {
        enable = true;
        address = yogaTs;
        port = 8080;
        prefixes = { v4 = "100.127.250.0/24"; v6 = "fd7a:115c:a1e0:250::/64"; };
        # Default-deny, plus the Radicle rule.
        acl.rules = [{ action = "accept"; src = [ "fleet@" ]; dst = [ "fleet@:8776" ]; }];
        enroll = { enable = true; allowedHosts = hosts; };
      };
    };
    seed = machine { name = "seed"; radicle = false; };
    hosta = machine { name = "hosta"; };
    hostb = machine { name = "hostb"; };
  };

  testScript = ''
    import json, time

    SIDE = "--socket=/run/tailscale-side/tailscaled.sock"
    user = "systemctl --user --machine=alice@.host"
    rad_home = "/home/alice/.radicle"
    failures = []

    def check(name, fn):
        with subtest(name):
            try:
                fn()
            except Exception as e:
                print(f"FAILED {name}: {e}")
                failures.append(name)

    def side_ip(m):
        st = json.loads(m.succeed(f"tailscale {SIDE} status --json"))
        return next((a for a in st["Self"].get("TailscaleIPs", []) if a.startswith("100.127.250.")), None)

    def join_tailscale(m, key):
        m.wait_for_unit("tailscaled.service")
        m.succeed(f"tailscale up --login-server https://controlts --auth-key {key} --hostname {m.name}")
        m.wait_until_succeeds("tailscale status --json | jq -e '.BackendState == \"Running\"'", timeout=60)

    def side_running(m):
        # tailnet-side-join retries every 30 s until the Tailscale tailnet is up: no hand step here.
        m.wait_until_succeeds(f"tailscale {SIDE} status --json | jq -e '.BackendState == \"Running\"'", timeout=240)

    start_all()
    controlts.wait_for_unit("headscale.service")
    controlts.wait_for_open_port(443)
    controlts.succeed("headscale users create infra")
    key = controlts.succeed("headscale preauthkeys -u 1 create --reusable").strip().splitlines()[-1]

    # The order the real fleet has: yoga on Tailscale and its headscale up, yoga enrolled, then the seed.
    join_tailscale(yoga, key)
    assert yoga.succeed("tailscale ip -4").strip() == "${yogaTs}", "yoga isn't ${yogaTs} on Tailscale"
    yoga.wait_until_succeeds("systemctl is-active headscale.service && headscale users list -o json | jq -e 'map(.name) | index(\"fleet\")'", timeout=120)
    side_running(yoga)
    join_tailscale(seed, key)
    side_running(seed)
    assert side_ip(seed) == "${seedSide}", f"the seed's side address is {side_ip(seed)}"

    # The real flow's one hand step: cops' first `rad init --public`, by its delegate, on the seed.
    seed.succeed("mkdir -p /root/seed/keys /root/cops && cp ${./fixtures/radicle/seed.key} /root/seed/keys/radicle && cp ${./fixtures/radicle/seed.pub} /root/seed/keys/radicle.pub && chmod 600 /root/seed/keys/radicle")
    seed.succeed("""cat > /root/seed/config.json <<'EOF'
    {"preferredSeeds": [], "node": {"alias": "seed", "listen": ["127.0.0.1:8776"], "peers": {"type": "static"}, "connect": [], "externalAddresses": [], "network": "main", "seedingPolicy": {"default": "allow"}}}
    EOF""")
    # The seed's node runs before cops exists, as the real seed does: the hosts update first.
    seed.succeed("systemd-run --unit=seed-radicle -p Environment=RAD_HOME=/root/seed -p Environment=HOME=/root radicle-node --config /root/seed/config.json")
    seed.wait_until_succeeds("ss -tlnH | grep -q '127.0.0.1:8776'", timeout=60)
    seed.succeed("cd /root/cops && git init -q -b master && git -c user.name=seed -c user.email=seed@fleet commit -q --allow-empty -m cops")
    rid = seed.succeed("cd /root/cops && RAD_HOME=/root/seed RAD_PASSPHRASE= rad init --name cops --default-branch master --description \"\" --public --no-confirm --no-seed 2>&1 | grep -oE 'rad:z[1-9A-HJ-NP-Za-km-z]+' | head -1").strip()
    assert rid == "${copsRid}", f"cops' RID is {rid}, not ${copsRid}"

    for m in [hosta, hostb]:
        join_tailscale(m, key)
        side_running(m)

    radicle_hosts = [yoga, hosta, hostb]
    # RD8i: the seed's node is up; each host's node starts after it (a restart resets radicle's
    # reconnect backoff from boot, when there was no seed yet).
    for m in radicle_hosts:
        m.succeed(f"{user} restart radicle-node.service")

    def all_side():
        for m in [yoga, seed, hosta, hostb]:
            ip = side_ip(m)
            assert ip, f"{m.name} has no side address"
            assert "tailscale0" in m.succeed("ip -o link"), f"{m.name} lost tailscale0"
            print(f"{m.name}: side {ip}")

    def enrolled():
        nodes = json.loads(yoga.succeed("headscale nodes list -o json"))
        names = sorted(n.get("given_name") or n.get("name") for n in nodes)
        print(f"enrolled: {names}")
        assert names == sorted(${builtins.toJSON hosts}), f"enrolled nodes: {names}"

    def own_keys():
        for m in radicle_hosts:
            m.wait_until_succeeds(f"test -s {rad_home}/keys/radicle", timeout=120)
            alias = m.succeed(f"su - alice -c 'RAD_HOME={rad_home} rad self --alias'").strip()
            assert alias == f"alice@{m.name}", f"{m.name}: alias {alias}"

    def replicated():
        try:
            fetched()
        finally:
            # RD8h's debug read: what each host's node knows, and which events fetched.
            for m in radicle_hosts:
                print(f"{m.name} routing: " + m.succeed(f"su - alice -c 'RAD_HOME={rad_home} rad node routing' 2>&1 | tail -3 || true").strip())
                print(f"{m.name} events: " + m.succeed("journalctl -o cat --no-pager | grep -E 'radicle-fetch-events: ' | head -6 || true").strip())

    def fetched():
        for m in radicle_hosts:
            m.wait_until_succeeds(f"test -d {rad_home}/storage/${lib.removePrefix "rad:" copsRid}", timeout=600)
            print(f"{m.name}: cops replicated")

    def our_seed_only():
        m = hosta
        exe = m.succeed(f"{user} show -p ExecStart --value radicle-node.service")
        cfg = next(w for w in exe.replace(";", " ").split() if w.startswith("/nix/store/") and w.endswith(".json"))
        m.succeed(f"jq -e '.node.connect == [\"${seedNid}@${seedSide}:8776\"] and .preferredSeeds == []' {cfg}")
        # rad auth's public bootstrap seeds, written into config.json; the pin must take them out.
        m.succeed(f"su - alice -c \"jq '.preferredSeeds = [\\\"z6MkrLMMsiPWUcNPHcRajuMi9mDfYckSoJyPwwnknocNYPm7@iris.radicle.xyz:8776\\\", \\\"z6Mkmqogy2qEM2ummccUthFEaaHvyYmYBYh3dbe9W4ebScxo@rosa.radicle.xyz:8776\\\"]' {rad_home}/config.json > /tmp/seeds.json && cp /tmp/seeds.json {rad_home}/config.json\"")
        m.succeed(f"{user} restart radicle-config-pin.service")
        got = m.execute(f"cmp {cfg} {rad_home}/config.json")[0]
        print(f"config.json {'is' if got == 0 else 'is NOT'} the store config: " + m.succeed(f"jq -c .preferredSeeds {rad_home}/config.json").strip())
        m.succeed(f"{user} restart radicle-policies.service || true")
        start = time.monotonic()
        stray = set()
        others = set()
        while time.monotonic() - start < 60:
            for line in m.succeed("ss -tnpH state syn-sent").splitlines():
                cols = line.split()
                owner = cols[-1] if "users:" in cols[-1] else ""
                peer = cols[-2] if owner else cols[-1]
                # Only Radicle's own dials count; tailscaled's are its own (log upload, control).
                if ("radicle" in owner or '"rad"' in owner) and not peer.startswith("127.0.0.1:"):
                    stray.add(peer)
                elif not peer.startswith("127.0.0.1:"):
                    others.add(f"{peer} {owner}")
            time.sleep(2)
        jlog = m.succeed("su - alice -c 'journalctl --user -u radicle-node -u radicle-policies -o cat --no-pager' || true")
        dials = sorted({l for l in jlog.splitlines() if ("onnect" in l or "Dial" in l or "radicle.xyz" in l) and "${seedSide}" not in l and "${seedNid}" not in l})
        print(f"radicle's stray SYNs: {sorted(stray)}; other processes' SYNs: {sorted(others)}; other dials: {dials[:5]}")
        assert got == 0, "config.json isn't the store config (rad auth's public seeds remain)"
        assert not stray, f"dialled other addresses: {sorted(stray)}"
        assert not dials, f"the node tried peers other than our seed: {dials[:5]}"

    def never_failed():
        for m in [yoga, seed, hosta, hostb]:
            # The whole journal, system and user (root sees both), from boot: RD8g.
            failed = m.succeed("journalctl -b -o cat | grep -E 'Failed to start' || true").strip()
            n = len(failed.splitlines())
            assert not failed, f"{m.name}: {n} failure lines, first: {failed.splitlines()[0]}"
            assert m.succeed("systemctl list-units --failed --plain --no-legend").strip() == "", f"{m.name}: failed units"

    def side_no_logs():
        for m in [yoga, seed, hosta, hostb]:
            pid = m.succeed("systemctl show -p MainPID --value tailscaled-side.service").strip()
            assert "--no-logs-no-support" in m.succeed(f"tr '\\0' ' ' < /proc/{pid}/cmdline"), f"{m.name}: the side daemon uploads logs"
            assert ":443" not in m.succeed(f"ss -tnpH | grep 'pid={pid},' || true"), f"{m.name}: the side daemon dialled :443"

    def down_server_cheap():
        # SJ1: the login server stops; a logged-out host's join must cost almost nothing, never end
        # failed, and join once the server is back.
        yoga.succeed("systemctl stop headscale.service")
        hosta.succeed(f"tailscale {SIDE} logout || true")
        hosta.succeed("systemctl restart tailnet-side-join.service")
        seen = hosta.succeed("for i in $(seq 600); do cat /sys/fs/cgroup/system.slice/tailnet-side-join.service/cgroup.procs 2>/dev/null || true; sleep 0.1; done | sort -u | wc -l").strip()
        print(f"tailnet-side-join processes seen in 60 s with the server down: {seen}")
        assert int(seen) <= 6, f"{seen} processes in 60 s"
        assert hosta.succeed("systemctl list-units --failed --plain --no-legend").strip() == "", "a failed unit"
        yoga.succeed("systemctl start headscale.service")
        hosta.wait_until_succeeds(f"tailscale {SIDE} status --json | jq -e '.BackendState == \"Running\"'", timeout=420)

    check("(1) all four side instances run beside Tailscale", all_side)
    check("(2) all four enrolled, with no hand step", enrolled)
    check("(3) each host made its own key, alias alice@<host>", own_keys)
    check("(4) cops replicates to all three hosts", replicated)
    check("(5) our seed only", our_seed_only)
    check("(6) no unit ever ended failed (headscale late, the repo not there yet)", never_failed)
    check("(7) the side daemon uploads no logs (--no-logs-no-support)", side_no_logs)
    check("(8) a down login server costs the join almost nothing, and it joins when it's back", down_server_cheap)
    assert not failures, f"failed: {failures}"
  '';
}
