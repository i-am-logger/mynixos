# The dev workspace's direnv stdlib (my/users/apps/dev/devenv/default.nix): inside the
# workspace it exports workspace.env, each value shell-escaped, and puts each of
# workspace.extraPackages on PATH. Runs the generated block in bash, with a value
# holding a space and both quotes, so an unescaped value fails here.
{ lib, nixpkgs, system, self, inputs }:

let
  hostPkgs = nixpkgs.legacyPackages.${system};
  value = ''a=b c 'd' "e"'';

  eval = lib.nixosSystem {
    specialArgs = {
      inherit inputs;
      inherit (inputs) disko impermanence vogix hypr-vogix lanzaboote self;
    };
    modules = [
      self.nixosModules.default
      inputs.home-manager.nixosModules.home-manager
      inputs.sops-nix.nixosModules.sops
      {
        boot.loader.grub.devices = [ "nodev" ];
        fileSystems."/" = {
          device = "tmpfs";
          fsType = "tmpfs";
        };
        system.stateVersion = "24.11";
        nixpkgs.hostPlatform = system;
        networking.hostName = "devenv-workspace";

        my.users.alice = {
          fullName = "Alice";
          apps.dev.tools.devenv = {
            enable = true;
            workspace = {
              directory = "Code";
              env.WORKSPACE_VALUE = value;
              extraPackages = [ hostPkgs.hello ];
            };
          };
          apps.dev.tools.direnv.enable = true;
        };
        home-manager = {
          useUserPackages = true;
          backupFileExtension = "backup";
          sharedModules = [{ home.stateVersion = "24.11"; }];
          users.alice = { };
        };
      }
    ];
  };

  stdlib = hostPkgs.writeText "direnvrc" eval.config.home-manager.users.alice.programs.direnv.stdlib;
in
{
  devenv-workspace = hostPkgs.runCommand "devenv-workspace" { } ''
    PATH_add() { added="$added $1"; }
    added=
    PWD=/home/alice/Code/repo
    . ${stdlib}
    [ "$WORKSPACE_VALUE" = ${lib.escapeShellArg value} ] || { echo "workspace.env not exported as given" >&2; exit 1; }
    case "$added " in *" ${hostPkgs.hello}/bin "*) ;; *) echo "workspace.extraPackages not on PATH: $added" >&2; exit 1 ;; esac
    unset WORKSPACE_VALUE; added=
    PWD=/home/alice/elsewhere
    . ${stdlib}
    [ -z "''${WORKSPACE_VALUE+set}$added" ] || { echo "the workspace leaks outside it" >&2; exit 1; }
    touch $out
  '';
}
