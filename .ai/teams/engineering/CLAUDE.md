# The engineering team, mynixos

This team owns building rows: failing test, fix, checks, a commit by path.
- `nix/` answers for the nix area.

## How this repo is built
- An option is declared in the file that implements it; `platforms/*.nix` decides where it exists, so reach needs no platform guard.
- One builder, `lib/mkSystem.nix`; per-user apps come from `mkApp` (`lib/mk-app.nix`), imported by relative path.
- A value enters as a typed option (`my/<category>/<item>/options.nix`); secrets are runtime paths, never store paths.
- Checks: `nix fmt`, `nix flake check --keep-going`; VM tests on demand: `nix build .#tests.x86_64-linux.<name> -L`.
