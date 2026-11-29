args:

# cargo-gc (CG2): wraps a Cargo command and then removes target-dir units no recent run used
# (research/cargo-gc.md). Off until asked; the package is pinned in packages/cargo-gc.
(import ../../../../../lib/mk-app.nix).mkApp args {
  path = "dev.tools.cargo-gc";
  option = {
    name = "cargo-gc";
    default = false;
    description = "cargo-gc, a Cargo target-dir garbage collector";
  };
  home = { pkgs, ... }: {
    home.packages = [ (pkgs.callPackage ../../../../../packages/cargo-gc { }) ];
  };
}
