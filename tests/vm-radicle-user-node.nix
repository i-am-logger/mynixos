# RD2 (.build/myoslabs-architect/rd2/radicle-user-nodes.md): mynixos's per-user Radicle node
# (my.users.<u>.apps.dev.tools.radicle.node) booted for real, beside a seed stand-in. (a) Its units
# are dormant without a key; (b) the key arrives and the node runs; (c) the store config has the
# notes' values, one connect entry; (d) the pin restores a drifted config.json; (e) no radicle
# listener and no 8776 in nft (RD1); (f) exactly one peer, the seed; (g) a stale control.sock doesn't
# stop the node. red = true runs a test-local store config that listens and has a second peer.
#
# Heavy (boots two VMs, needs /dev/kvm) => `tests` output:
#   nix build .#tests.<sys>.vm-radicle-user-node -L
{ self, inputs, system, nixpkgs, red ? false, ... }:

let
  pkgs = import nixpkgs {
    inherit system;
    config.allowUnfree = true;
  };

  seedNid = "z6MksBiZz5A2o7vh5WA2uiPsTN4a76PDEBnPwuQc1RjbQZt5";
  seedPub = "ssh-ed25519 AAAAC3NzaC1lZDI1NTE5AAAAIL0soL62TfVfX7JMl4wN+EfZ2gvKFWCFuO+QhdI4ecEK";
in
pkgs.testers.runNixOSTest {
  name = "vm-radicle-user-node" + pkgs.lib.optionalString red "-red";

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

  nodes = {
    seed = { lib, ... }: {
      imports = [
        self.nixosModules.default
        inputs.home-manager.nixosModules.home-manager
        inputs.sops-nix.nixosModules.sops
      ];

      boot.loader.grub.enable = false;
      system.stateVersion = "24.11";
      networking.hostName = lib.mkForce "seed";
      virtualisation = {
        memorySize = 2048;
        cores = 2;
      };

      home-manager = {
        useUserPackages = true;
        backupFileExtension = "backup";
        extraSpecialArgs = { inherit inputs; };
        sharedModules = [{ home.stateVersion = "24.11"; }];
      };

      my = {
        system.enable = true;
        system.hostname = "seed";
        theming.enable = false;
        secrets.enable = true;
        network.tailscale.enable = true;

        infra.radicle = {
          enable = true;
          publicKey = seedPub;
          node = {
            externalAddresses = [ "seed:8776" ];
            defaultSeedingPolicy = "allow";
          };
        };
      };

      # Test-only overrides: the fixture key replaces the sops secret (the
      # path is a store path, which still takes the LoadCredential branch),
      # and the LAN interface stands in for tailscale0.
      # As vm-radicle's seed: the fixture key replaces the sops secret, and the LAN stands in
      # for tailscale0.
      services.radicle.privateKey = lib.mkForce "${./fixtures/radicle/seed.key}";
      sops.secrets = lib.mkForce { };
      networking.firewall.allowedTCPPorts = [ 8776 ];
    };

    machine = { lib, pkgs, ... }: {
      imports = [
        self.nixosModules.default
        inputs.home-manager.nixosModules.home-manager
        inputs.sops-nix.nixosModules.sops
      ];

      boot.loader.grub.enable = false;
      system.stateVersion = "24.11";
      networking.hostName = lib.mkForce "machine";
      virtualisation.memorySize = 2048;
      environment.systemPackages = [ pkgs.iproute2 pkgs.jq pkgs.nftables ];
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
        users.alice = {
          fullName = "Alice Example";
          description = "Alice Example";
          email = "alice@example.com";
          apps.dev.tools.radicle = {
            enable = true;
            node = {
              enable = true;
              connect = [ "${seedNid}@seed:8776" ];
            };
          };
        };
      };

      # The red run: the node runs a test-local store config that listens and has a second peer.
      home-manager.users.alice.systemd.user.services.radicle-node.Service.ExecStart = lib.mkIf red (lib.mkForce
        "${pkgs.radicle-node}/bin/radicle-node --config ${pkgs.writeText "radicle-red-config.json" (builtins.toJSON {
          node = {
            alias = "alice";
            listen = [ "0.0.0.0:8776" ];
            peers.type = "static";
            externalAddresses = [ ];
            seedingPolicy.default = "block";
            connect = [ "${seedNid}@seed:8776" "${seedNid}@machine:8776" ];
          };
          preferredSeeds = [ ];
        })}");
    };
  };

  testScript = ''
    home = "/home/alice"
    user = "systemctl --user --machine=alice@.host"
    units = ["radicle-config-pin.service", "radicle-node.socket", "radicle-node.service"]
    failures = []

    def check(name, fn):
        with subtest(name):
            try:
                fn()
            except Exception as e:
                print(f"FAILED {name}: {e}")
                failures.append(name)

    def store_config():
        exe = machine.succeed(f"{user} show -p ExecStart --value radicle-node.service")
        return next(w for w in exe.replace(";", " ").split() if w.startswith("/nix/store/") and w.endswith(".json"))

    start_all()
    seed.wait_for_unit("radicle-node.service")
    seed.wait_for_open_port(8776)
    machine.wait_for_unit("user@1000.service")

    def dormant():
        for u in units:
            state = machine.succeed(f"{user} show -p ActiveState --value {u}").strip()
            cond = machine.succeed(f"{user} show -p ConditionResult --value {u}").strip()
            print(f"{u}: {state}, condition {cond}")
            assert state != "failed", f"{u} failed without a key"
            assert state != "active", f"{u} is active without a key"

    def key_arrives():
        machine.succeed(f"install -d -o alice -g users -m 700 {home}/.radicle {home}/.radicle/keys")
        machine.succeed(f"install -o alice -g users -m 600 ${./fixtures/radicle/dev.key} {home}/.radicle/keys/radicle")
        machine.succeed(f"install -o alice -g users -m 644 ${./fixtures/radicle/dev.pub} {home}/.radicle/keys/radicle.pub")
        machine.succeed(f"{user} start radicle-config-pin.service radicle-node.socket radicle-node.service")
        machine.wait_until_succeeds(f"{user} is-active radicle-node.service", timeout=60)

    def store_values():
        cfg = store_config()
        print(machine.succeed(f"jq -c . {cfg}"))
        machine.succeed(f"jq -e '.node.listen == [] and .node.peers.type == \"static\" and .node.externalAddresses == [] and .node.seedingPolicy.default == \"block\" and .preferredSeeds == [] and (.node.connect | length) == 1' {cfg}")

    def pin_holds():
        cfg = store_config()
        machine.succeed(f"jq '.preferredSeeds = [\"z6Mkdrift@drift:8776\"]' {cfg} > /tmp/drift.json && install -o alice -g users -m 600 /tmp/drift.json {home}/.radicle/config.json")
        machine.succeed(f"{user} restart radicle-config-pin.service")
        machine.succeed(f"cmp {cfg} {home}/.radicle/config.json")

    def no_listener():
        listening = machine.succeed("ss -tlnpH").strip()
        print(f"listening: {listening!r}")
        assert "radicle-node" not in listening, "radicle-node listens"
        assert "8776" not in machine.succeed("nft list ruleset"), "8776 is in the firewall ruleset"

    def one_peer():
        machine.wait_until_succeeds("ss -tnp state established '( dport = :8776 )' | grep -q radicle-node", timeout=120)
        sessions = machine.succeed("ss -tnH state established '( dport = :8776 or sport = :8776 )'").strip().splitlines()
        print(f"sessions: {sessions}")
        assert len(sessions) == 1, f"{len(sessions)} radicle sessions, not one"

    def stale_socket():
        machine.succeed(f"{user} stop radicle-node.service radicle-node.socket")
        machine.succeed(f"rm -f {home}/.radicle/node/control.sock; su alice -c \"${pkgs.python3}/bin/python3 -c 'import socket; socket.socket(socket.AF_UNIX).bind(\\\"{home}/.radicle/node/control.sock\\\")'\"")
        machine.succeed(f"test -S {home}/.radicle/node/control.sock")
        machine.succeed(f"{user} start radicle-node.socket radicle-node.service")
        machine.wait_until_succeeds(f"{user} is-active radicle-node.service", timeout=60)

    check("(a) dormant without a key", dormant)
    check("(b) the key arrives and the node runs", key_arrives)
    check("(c) the store config has the notes' values, one connect entry", store_values)
    check("(d) the pin restores config.json", pin_holds)
    check("(e) no radicle listener, no 8776 in nft (RD1)", no_listener)
    check("(f) exactly one peer, the seed", one_peer)
    check("(g) a stale control.sock doesn't stop the node", stale_socket)
    assert not failures, f"failed: {failures}"
  '';
}
