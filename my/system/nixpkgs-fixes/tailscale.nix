# tailscale 1.106.3 makes WireGuard handshakes between supporting peers hybrid post-quantum
# (ML-KEM-768, Noise IKhfs). nixpkgs is still on 1.104.7. One overlay on pkgs.tailscale reaches
# services.tailscale.package and the side tailnet's daemon, which runs pkgs.tailscale directly.
# Both nixpkgs patches are already in v1.106.3, so none are carried. The version, the binary's
# version stamp (ldflags) and the Go modules all follow finalAttrs. The guard drops the overlay
# once nixpkgs reaches 1.106.3; then delete this file.
_final: prev: {
  tailscale =
    if prev.lib.versionOlder prev.tailscale.version "1.106.3" then
      prev.tailscale.overrideAttrs
        (_old: {
          version = "1.106.3";
          src = prev.fetchFromGitHub {
            owner = "tailscale";
            repo = "tailscale";
            tag = "v1.106.3";
            hash = "sha256-xdNOzdp+ZI4y2zL4nYnvccFxq/cchQ+S3AG3Qwyf2/w=";
          };
          patches = [ ];
          vendorHash = "sha256-OtxkMh/cpH2wN0+yThIRCVgtTwzK7rCqDl0LDgrVEYg=";
        })
    else
      prev.tailscale;
}
