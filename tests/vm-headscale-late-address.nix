# RD8j: headscale on an address the machine doesn't have at boot (yoga's Tailscale IP, before
# tailscaled is up). headscale listens on [::] whatever `address` is (server_url keeps it), its port
# is open on tailscale0 only, and headscale-create-users waits for the socket and never ends failed.
# Assertions: (1) headscale runs and create-users made its user, not failed; (2) the port can't be
# reached from the LAN.
#
#   nix build .#tests.<sys>.vm-headscale-late-address -L
{ self, inputs, system, nixpkgs, ... }:

let
  pkgs = import nixpkgs { inherit system; config.allowUnfree = true; };
in
pkgs.testers.runNixOSTest {
  name = "vm-headscale-late-address";

  node.specialArgs = {
    inherit inputs self;
    inherit (inputs) disko impermanence vogix hypr-vogix lanzaboote sops-nix;
  };
  node.pkgsReadOnly = false;

  nodes = {
    server = { lib, ... }: {
      imports = [
        self.nixosModules.default
        inputs.home-manager.nixosModules.home-manager
        inputs.sops-nix.nixosModules.sops
      ];
      boot.loader.grub.enable = false;
      system.stateVersion = "24.11";
      networking.hostName = lib.mkForce "server";
      environment.systemPackages = [ pkgs.jq ];
      my = {
        system.enable = true;
        system.hostname = "server";
        theming.enable = false;
        # An address this machine doesn't have: a Tailscale IP before tailscaled is up.
        network.headscale = { enable = true; address = "100.64.9.9"; port = 8080; users = [ "fleet" ]; };
      };
    };
    lan = { pkgs, ... }: { environment.systemPackages = [ pkgs.netcat-openbsd ]; };
  };

  testScript = ''
    start_all()
    server.wait_for_unit("multi-user.target")
    with subtest("(1) headscale runs and create-users made its user"):
        server.wait_until_succeeds("systemctl is-active headscale.service", timeout=60)
        server.wait_until_succeeds("headscale users list -o json | jq -e 'map(.name) | index(\"fleet\")'", timeout=120)
        server.wait_until_fails("systemctl is-active --quiet headscale-create-users.service && false || systemctl is-failed --quiet headscale-create-users.service", timeout=150)
        server.fail("journalctl -b -o cat | grep -E 'Failed to start Create Headscale users'")
    with subtest("(2) the port can't be reached from the LAN"):
        server.wait_for_open_port(8080)
        lan.fail("nc -z -w 3 server 8080")
  '';
}
