{
  description = "mynixos - A typed functional DSL for NixOS configuration";

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";

    # Partition management
    disko = {
      url = "github:nix-community/disko/1dd30c29c88d99ce295f15e27f93c49bc5fbae07"; # no tag on the locked commit (rule 10)
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Tmpfs persistence
    impermanence = {
      url = "github:nix-community/impermanence/fa627f4c8b8e92f58f58a73d99ee4e1304e64eb2"; # no tag on the locked commit (rule 10)
      inputs = {
        nixpkgs.follows = "nixpkgs";
        home-manager.follows = "home-manager";
      };
    };

    # User configuration and dotfiles
    home-manager = {
      # The fork has no tags yet, so a commit (docs/nix-rules.md rule 10): the tip
      # of its feature/webapps-module branch, which carries the webapps module.
      url = "github:i-am-logger/home-manager/e320a2a9b95b7b32d1d9495c07a7c91a5acee03a";
      inputs.nixpkgs.follows = "nixpkgs";
    };


    # Runtime theme management.
    #
    # A commit, never a branch: a branch pin moves the input under the lock
    # whenever someone pushes, and what a host runs stops being what the lock
    # says. vogix master at its 1.0.0-unstable restart (decisions 0192), which
    # has no tag yet (rule 10).
    vogix = {
      url = "git+file:///home/logger/Code/logger/vogix?rev=4a8fc91fd9ae1bae581af6ffdd85fa4af9553c3c"; # the local checkout, committed state
      inputs = {
        nixpkgs.follows = "nixpkgs";
        home-manager.follows = "home-manager";
        tinted-schemes.url = "github:i-am-logger/tinted-schemes";
        # Track vogix16-themes directly rather than through vogix's lock (which
        # can lag its releases). Still pinned by flake.lock — a `nix flake update`
        # is what pulls in the newest theme set.
        vogix16-themes.url = "github:i-am-logger/vogix16-themes";
        rust-overlay.follows = "lanzaboote/rust-overlay";
        devenv.inputs.git-hooks.follows = "git-hooks";
      };
    };

    # The default terminal (my/users/environment/mynixos.nix). Its own nixpkgs,
    # not ours: baud builds with a pinned nightly rustc from its own
    # rust-overlay, and following our nixpkgs would move that toolchain under
    # it. Pinned to the public repository's master by the lock.
    baud.url = "github:baud-terminal/baud/7fd783092e2fdec2cb229848b5aa0f4be79ddc78"; # no tag on the locked commit (rule 10)

    # Monochromatic screen overlay for Hyprland
    hypr-vogix = {
      url = "github:i-am-logger/hypr-vogix/4bcbb95186432d76bf8d701c83f9ddec3e7c4710"; # no tag on the locked commit (rule 10)
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Secure boot
    lanzaboote = {
      url = "github:nix-community/lanzaboote/69c7f74b872aae4f360bdd0050106e0fddfed7aa"; # no tag on the locked commit (rule 10)
      inputs = {
        nixpkgs.follows = "nixpkgs";
        pre-commit.inputs.nixpkgs.follows = "nixpkgs";
      };
    };

    # Hardware configurations
    # macOS system configuration. mkSystem dispatches to nix-darwin's
    # darwinSystem when `platform = "darwin"`.
    #
    # nix-darwin and nixpkgs must agree on nixos-render-docs' CLI (the
    # darwin-manual build passes flags that move between releases), so this
    # follows our nixpkgs rather than pinning independently.
    nix-darwin = {
      url = "github:nix-darwin/nix-darwin/ff0e21a414d4547183396da1b44a66f2577b65e9"; # no tag on the locked commit (rule 10)
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Homebrew, installed and pinned declaratively. nix-darwin's `homebrew.*`
    # module only writes a Brewfile and runs `brew bundle` — it does NOT install
    # Homebrew, so this is what makes that module usable at all.
    nix-homebrew.url = "github:zhaofengli/nix-homebrew/52bc87da3f30c2261a6d1cfef3c892097b53daeb"; # no tag on the locked commit (rule 10)

    # Secrets management
    sops-nix = {
      url = "github:Mic92/sops-nix/11e5885d241743ff0193465d533b20e754bc3ce0"; # no tag on the locked commit (rule 10)
      inputs.nixpkgs.follows = "nixpkgs";
    };

    # Development tooling
    treefmt-nix = {
      url = "github:numtide/treefmt-nix/0d6d739a833ba9a9c93034862e4a7b061a062a1c"; # no tag on the locked commit (rule 10)
      inputs.nixpkgs.follows = "nixpkgs";
    };

    git-hooks = {
      url = "github:cachix/git-hooks.nix/204b6977e00caac19e2313015a598543ca7be150"; # no tag on the locked commit (rule 10)
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    { self
    , nixpkgs
    , impermanence
    , lanzaboote
    , treefmt-nix
    , git-hooks
    , ...
    }@inputs:
    let
      inherit (nixpkgs) lib;

      # Systems whose CHECKS we can run. Linux only, and deliberately so: most
      # of tests/ builds a real `lib.nixosSystem` for the given system, which is
      # meaningless on darwin. Measured — with aarch64-darwin in this list,
      # `checks.aarch64-darwin.real-system-pkgs` and the `smoke-*` tests fail to
      # evaluate, while `module-eval-*` and `formatting` are fine. Rather than
      # ship a half-broken `nix flake check`, checks stay Linux-only.
      supportedSystems = [ "x86_64-linux" "aarch64-linux" ];
      forAllSystems = lib.genAttrs supportedSystems;

      # Systems we can DEVELOP mynixos on. This repo is now edited from a Mac, so
      # `nix fmt`, `nix develop` and `nix run` have to work there — none of which
      # build a NixOS system, so none of them have the problem above.
      devSystems = supportedSystems ++ [ "aarch64-darwin" ];
      forAllDevSystems = lib.genAttrs devSystems;

      # mynixos library functions
      mynixosLib = import ./lib {
        inherit
          inputs
          lib
          nixpkgs
          self
          ;
      };

      # treefmt configuration (shared between formatter and checks)
      treefmtEval = forAllDevSystems (system:
        treefmt-nix.lib.evalModule nixpkgs.legacyPackages.${system} ./treefmt.nix
      );

      # pre-commit hooks, defined over devSystems rather than supportedSystems.
      # `checks` is Linux-only because its tests build real NixOS systems, but
      # `nix develop` has to work on darwin and its shell needs these hooks, so
      # devShells consumes this directly instead of reaching into checks.
      preCommitCheck = forAllDevSystems (system:
        git-hooks.lib.${system}.run {
          src = self;
          hooks = {
            treefmt = {
              enable = true;
              package = treefmtEval.${system}.config.build.wrapper;
            };
            statix.enable = true;
            deadnix.enable = true;
          };
        }
      );

      # Security key type constructors (exported in lib for use in configs)
      securityKeys = {
        yubikey =
          { serialNumber
          , gpgKeyId ? null
          , ...
          }:
          {
            type = "yubikey";
            inherit serialNumber gpgKeyId;
          };

        solokey =
          { serialNumber, ... }:
          {
            type = "solokey";
            inherit serialNumber;
          };

        nitrokey =
          { serialNumber, ... }:
          {
            type = "nitrokey";
            inherit serialNumber;
          };
      };

      # Hardware profiles (exported in lib for use in configs)
      hardware = {
        motherboards = {
          gigabyte = {
            trx50-aero-d = ./my/hardware/motherboards/gigabyte/trx50-aero-d;
            x870e-aorus-elite-wifi7 = ./my/hardware/motherboards/gigabyte/x870e-aorus-elite-wifi7;
          };
        };
        laptops = {
          apple = {
            macbook-pro-m5-max = ./my/hardware/laptops/apple/macbook-pro-m5-max;
          };
          lenovo = {
            legion-16irx8h = ./my/hardware/laptops/lenovo/legion-16irx8h;
          };
        };
        cooling = {
          nzxt = {
            kraken-elite-rgb = {
              elite-240-rgb = ./my/hardware/cooling/nzxt/kraken-elite-rgb/elite-240-rgb;
            };
          };
        };
      };


    in
    {
      # Main NixOS module providing the `my.*` namespace.
      #
      # The module set itself lives in ./platforms/ -- see platforms/common.nix
      # for how platform reach is expressed (it is a matter of WHICH FILE imports
      # a module, not of a `pkgs.stdenv.hostPlatform.isX` test).
      #
      # impermanence and lanzaboote are listed here rather than in
      # platforms/linux.nix because they are flake input *values*, not paths.
      nixosModules.default = {
        imports = [
          ./platforms/linux.nix
          impermanence.nixosModules.impermanence
          lanzaboote.nixosModules.lanzaboote
        ];
      };


      # Main nix-darwin module providing the `my.*` namespace.
      #
      # nix-homebrew is listed here, not in platforms/darwin.nix, for the same
      # reason impermanence and lanzaboote are listed above: it is a flake input
      # *value* rather than a path. my/system/homebrew writes `nix-homebrew.*`,
      # which only exists once this module is loaded — nix-darwin's own
      # `homebrew.*` module writes a Brewfile and runs `brew bundle`, but does
      # not install Homebrew itself.
      darwinModules.default = {
        imports = [
          ./platforms/darwin.nix
          inputs.nix-homebrew.darwinModules.nix-homebrew
        ];
      };

      # Export library functions
      lib = mynixosLib // {
        inherit securityKeys hardware;
      };

      # Formatter (treefmt: nix + shell + yaml)
      formatter = forAllDevSystems (system: treefmtEval.${system}.config.build.wrapper);

      # Checks (run via `nix flake check`)
      checks = forAllSystems (system:
        let
          moduleEvalTests = import ./tests/module-eval.nix {
            inherit lib nixpkgs system self inputs;
          };
          typeValidationTests = import ./tests/type-validation.nix {
            inherit lib nixpkgs system self inputs;
          };
          smokeTests = import ./tests/integration-smoke.nix {
            inherit self inputs system;
          };
          edgeCaseTests = import ./tests/persistence-and-edge-cases.nix {
            inherit self inputs system;
          };
          # Regression: evaluate a system the mkSystem way (pkgs NOT in
          # specialArgs) so mkApp's pkgs sourcing is actually exercised.
          realPkgsTest = import ./tests/real-system-pkgs.nix {
            inherit lib nixpkgs system self inputs;
          };
          # Asserts which my.users options each platform declares. Pure eval, so
          # a Linux runner enumerates the darwin module set without building it.
          userOptionReachTest = import ./tests/user-option-reach.nix {
            inherit lib nixpkgs system self inputs;
          };

          # mkSystem itself: platform dispatch, argument rejection, `my` layering
          # and the per-user linux/darwin tiers.
          mkSystemTests = import ./tests/mksystem.nix {
            inherit lib nixpkgs system self inputs;
          };

          # What platforms/oci-variant.nix has to undo, and the guard that turns a
          # silently-skipped firewall into a failure.
          ociPlatformTests = import ./tests/oci-platform.nix {
            inherit lib nixpkgs system self inputs;
          };

          # Secrets must never land in /nix/store. Guards the flake-input
          # interpolation that copies a whole directory in as a side effect.
          secretsStorePolicyTests = import ./tests/secrets-store-policy.nix {
            inherit lib nixpkgs system self inputs;
          };

          # Which unit is allowed to take a role's PID 1 down, and which one
          # must never be.
          tailnetLivenessTests = import ./tests/tailnet-liveness.nix {
            inherit lib nixpkgs system self inputs;
          };

          # The probe's verdicts, run as sequences against the generated script.
          tailnetLivenessProbeTests = import ./tests/tailnet-liveness-probe.nix {
            inherit lib nixpkgs system self inputs;
          };

          # my.virtualisation.containers: the restart pacing that tells a
          # self-healing role from a crash loop, and the passt overlay.
          virtualisationContainersTests = import ./tests/virtualisation-containers.nix {
            inherit lib nixpkgs system self inputs;
          };

          # The pasta crash itself, INDUCED rather than asserted: the unpatched
          # build must still die, which is how "nixpkgs carries the fix now"
          # announces itself instead of leaving a dead overlay in the tree.
          # Inputs pinned by tag or rev, never by a branch (MN1).
          inputPinsTest = import ./tests/input-pins.nix {
            inherit lib nixpkgs system;
          };

          # my.hardware.sensors: the parts, the manifest and its refusals.
          hardwareSensorsTests = import ./tests/hardware-sensors.nix {
            inherit lib nixpkgs system self inputs;
          };

          # CLAUDE.md and docs/nix-rules.md stay under their byte limits.
          instructionsSizeTest = import ./tests/instructions-size.nix {
            inherit lib nixpkgs system;
          };

          passtNullFlowTest = import ./tests/passt-null-flow.nix {
            inherit lib nixpkgs system self inputs;
          };

          # flake.lock holds one nixpkgs, plus the named exceptions (baud's pin).
          singleNixpkgsTest = import ./tests/single-nixpkgs.nix {
            inherit lib nixpkgs system self inputs;
          };

          # devenv's Nix libraries carry the stale-lock patch, where a user's app
          # installs them from, without compiling them.
          devenvLockPatchTest = import ./tests/devenv-lock-patch.nix {
            inherit lib nixpkgs system self inputs;
          };

          # The dev workspace's stdlib exports workspace.env and puts extraPackages on PATH.
          devenvWorkspaceTest = import ./tests/devenv-workspace.nix {
            inherit lib nixpkgs system self inputs;
          };

          # A signing service: its key delivery, account, socket and refusals.
          signingServiceTests = import ./tests/signing-service.nix {
            inherit lib nixpkgs system self inputs;
          };

          # The darwin module set, evaluated from a Linux runner. Only `config`
          # is read, so no aarch64-darwin builder is needed.
          darwinSmokeTests = import ./tests/darwin-smoke.nix {
            inherit lib nixpkgs system self inputs;
          };

          # my/hardware/display/layout.nix on its own: placement arithmetic and
          # the refusals, without a NixOS evaluation.
          displayLayoutTests = import ./tests/display-layout.nix {
            inherit lib nixpkgs system self inputs;
          };
        in
        {
          formatting = treefmtEval.${system}.config.build.check self;

          pre-commit = preCommitCheck.${system};
        } // lib.mapAttrs' (name: value: lib.nameValuePair "module-eval-${name}" value) moduleEvalTests
        // lib.mapAttrs' (name: value: lib.nameValuePair name value) typeValidationTests
        // smokeTests
        // edgeCaseTests
        // realPkgsTest
        // userOptionReachTest
        // mkSystemTests
        // darwinSmokeTests
        // devenvLockPatchTest
        // devenvWorkspaceTest
        // secretsStorePolicyTests
        // signingServiceTests
        // ociPlatformTests
        // tailnetLivenessTests
        // tailnetLivenessProbeTests
        // virtualisationContainersTests
        // passtNullFlowTest
        // singleNixpkgsTest
        // instructionsSizeTest
        // hardwareSensorsTests
        // inputPinsTest
        // displayLayoutTests
      );

      # Heavy booting VM tests, kept OUT of `checks` so `nix flake check` stays
      # light and KVM-free (it is part of the pre-push routine). Run on demand:
      #   nix build .#tests.<system>.vm-system -L
      tests = forAllSystems (system: {
        vm-system = import ./tests/vm-system.nix {
          inherit self inputs system lib nixpkgs;
        };
        # The graphical login end to end (SDDM + the vogix greeter), with the
        # vogix overlay arriving through my/theming/vogix like on a real host:
        #   nix build .#tests.<system>.vm-login -L
        vm-login = import ./tests/vm-login.nix {
          inherit self inputs system lib nixpkgs;
        };
        # A switch that only changes the system packages leaves pcscd running:
        #   nix build .#tests.<system>.vm-pcscd-switch -L
        vm-pcscd-switch = import ./tests/vm-pcscd-switch.nix {
          inherit self inputs system lib nixpkgs;
        };
        # The locked audit rules load at boot and survive a switch (S3):
        #   nix build .#tests.<system>.vm-audit-rules -L
        vm-audit-rules = import ./tests/vm-audit-rules.nix {
          inherit self inputs system lib nixpkgs;
        };
        # /etc/machine-id survives a reboot on a tmpfs root, and a running host
        # keeps its id at its first switch:
        #   nix build .#tests.<system>.vm-machine-id -L
        vm-machine-id = import ./tests/vm-machine-id.nix {
          inherit self inputs system lib nixpkgs;
        };
        # Each herdr pane in its own scope under panes.slice (PANES1):
        #   nix build .#tests.<system>.vm-herdr-panes -L
        vm-herdr-panes = import ./tests/vm-herdr-panes.nix {
          inherit self inputs system lib nixpkgs;
        };
        # The passwordless rebuild covers only rebuild-system's lines (S2B):
        #   nix build .#tests.<system>.vm-nopasswd-rebuild -L
        vm-nopasswd-rebuild = import ./tests/vm-nopasswd-rebuild.nix {
          inherit self inputs system lib nixpkgs;
        };
        # BM2's projects binds boot with no ordering cycle (gen 49 regression):
        #   nix build .#tests.<system>.vm-claude-projects-binds -L
        vm-claude-projects-binds = import ./tests/vm-claude-projects-binds.nix {
          inherit self inputs system lib nixpkgs;
        };
        # Claude accounts keyed account@domain from a private file (AC8):
        #   nix build .#tests.<system>.vm-claude-accounts -L
        vm-claude-accounts = import ./tests/vm-claude-accounts.nix {
          inherit self inputs system lib nixpkgs;
        };
        # sshd starts on an empty /persist; its host key survives a reboot (SSH1):
        #   nix build .#tests.<system>.vm-ssh-host-keys -L
        vm-ssh-host-keys = import ./tests/vm-ssh-host-keys.nix {
          inherit self inputs system lib nixpkgs;
        };
        # A boot install clears the firmware's pinned default entry (BL1):
        #   nix build .#tests.<system>.vm-boot-default-pin -L
        vm-boot-default-pin = import ./tests/vm-boot-default-pin.nix {
          inherit self inputs system lib nixpkgs;
        };
        # A named specialisation is the systemd-boot default (BL2):
        #   nix build .#tests.<system>.vm-boot-default-specialisation -L
        vm-boot-default-specialisation = import ./tests/vm-boot-default-specialisation.nix {
          inherit self inputs system lib nixpkgs;
        };
        # The desktop keeps the CPU under build load (LD2e):
        #   nix build .#tests.<system>.vm-desktop-priority -L
        vm-desktop-priority = import ./tests/vm-desktop-priority.nix {
          inherit self inputs system lib nixpkgs;
        };
        # sgdisk flushes only its own target, not every disk (LD2s):
        #   nix build .#tests.<system>.vm-sgdisk-fsync -L
        vm-sgdisk-fsync = import ./tests/vm-sgdisk-fsync.nix { inherit nixpkgs system; };
        vm-sgdisk-fsync-stock = import ./tests/vm-sgdisk-fsync.nix {
          inherit nixpkgs system;
          patched = false;
        };
        # The lock checks under LD2e, on a real Hyprland (LD2b):
        #   nix build .#tests.<system>.vm-desktop-lock -L
        vm-desktop-lock = import ./tests/vm-desktop-lock.nix {
          inherit self inputs system lib nixpkgs;
        };
        # A switch keeps working once a session has started; helix's config isn't clobbered (HX1):
        #   nix build .#tests.<system>.vm-helix-switch -L
        vm-helix-switch = import ./tests/vm-helix-switch.nix {
          inherit self inputs system lib nixpkgs;
        };
        # The desktop's memory, a slow disk's own dirty limit, and the build dir (LD2d):
        #   nix build .#tests.<system>.vm-desktop-memory-io -L
        vm-desktop-memory-io = import ./tests/vm-desktop-memory-io.nix {
          inherit self inputs system lib nixpkgs;
        };
        # An empty incus network pid file is cleared before incus starts (IN1b):
        #   nix build .#tests.<system>.vm-incus-pidfile -L
        vm-incus-pidfile = import ./tests/vm-incus-pidfile.nix {
          inherit self inputs system lib nixpkgs;
        };
        # incus waits for its pool's mount (IN1d):
        #   nix build .#tests.<system>.vm-incus-pool-mount -L
        vm-incus-pool-mount = import ./tests/vm-incus-pool-mount.nix {
          inherit self inputs system lib nixpkgs;
        };
        # The per-user Radicle node, booted (RD2):
        #   nix build .#tests.<system>.vm-radicle-user-node -L
        vm-radicle-user-node = import ./tests/vm-radicle-user-node.nix {
          inherit self inputs system lib nixpkgs;
        };
        vm-radicle-user-node-red = import ./tests/vm-radicle-user-node.nix {
          inherit self inputs system lib nixpkgs;
          red = true;
        };
        # my.performance.desktop's drop-ins keep the user manager's PATH (LD3s):
        #   nix build .#tests.<system>.vm-desktop-path -L
        vm-desktop-path = import ./tests/vm-desktop-path.nix {
          inherit self inputs system lib nixpkgs;
        };
        # Every machine connected by its configuration alone (RD8):
        #   nix build .#tests.<system>.vm-fleet-connected -L
        vm-fleet-connected = import ./tests/vm-fleet-connected.nix {
          inherit self inputs system lib nixpkgs;
        };
        vm-fleet-connected-red = import ./tests/vm-fleet-connected.nix {
          inherit self inputs system lib nixpkgs;
          red = true;
        };
        # headscale on an address absent at boot (RD8j):
        vm-headscale-late-address = import ./tests/vm-headscale-late-address.nix {
          inherit self inputs system lib nixpkgs;
        };
        # A signing service end to end: git signs through its socket, and every
        # other way to the key refuses a client:
        #   nix build .#tests.<system>.vm-signing-service -L
        vm-signing-service = import ./tests/vm-signing-service.nix {
          inherit self inputs system lib nixpkgs;
        };
        # sops-nix decrypts a secret sealed to a hybrid post-quantum age recipient:
        #   nix build .#tests.<system>.vm-sops-age-pq -L
        vm-sops-age-pq = import ./tests/vm-sops-age-pq.nix {
          inherit self inputs system lib nixpkgs;
        };
        # An ML-DSA user key logs in over SSH; sudo through the agent refuses it:
        #   nix build .#tests.<system>.vm-pq-user-keys -L
        vm-pq-user-keys = import ./tests/vm-pq-user-keys.nix {
          inherit self inputs system lib nixpkgs;
        };
        # The Radicle forge end to end: two VMs on an isolated net (a private
        # network by construction), seed + CI + a workstation profile pushing:
        #   nix build .#tests.<system>.vm-radicle -L
        vm-radicle = import ./tests/vm-radicle.nix {
          inherit self inputs system lib nixpkgs;
        };
        # The RKE2 + Cilium cluster end to end: two VMs on an isolated net, the
        # pod route MTU asserted as a number, a node rebooting back into its own
        # identity, and Hubble actually reporting a flow:
        #   nix build .#tests.<system>.vm-rke2-cluster -L
        vm-rke2-cluster = import ./tests/vm-rke2-cluster.nix {
          inherit self inputs system lib nixpkgs;
        };
        # The graphical session surviving a user-manager restart: hyprctl is
        # stubbed, so this exercises the re-import and the re-raise without a
        # compositor (see the file header for why the real one is out of scope):
        #   nix build .#tests.<system>.vm-session-recovery -L
        vm-session-recovery = import ./tests/vm-session-recovery.nix {
          inherit self inputs system lib nixpkgs;
        };
        # The liveness escalation end to end: a real tailnet, a real role
        # container, and the exit status crossing from guest PID 1 to the host's
        # service manager -- plus the negative half, where an outage that clears
        # inside the hysteresis costs nothing:
        #   nix build .#tests.<system>.vm-tailnet-liveness -L
        vm-tailnet-liveness = import ./tests/vm-tailnet-liveness.nix {
          inherit self inputs system lib nixpkgs;
        };
      });


      # Dev shell with pre-commit hooks installed
      devShells = forAllDevSystems (system:
        let
          pkgs = nixpkgs.legacyPackages.${system};
          pre-commit = preCommitCheck.${system};
        in
        {
          default = pkgs.mkShell {
            inherit (pre-commit) shellHook;
            buildInputs = pre-commit.enabledPackages ++ [
              pkgs.statix
              pkgs.deadnix
              pkgs.shellcheck
              pkgs.shfmt
              pkgs.nixpkgs-fmt
            ];
          };
        }
      );

      # Runnable demos and utilities.
      #
      # forAllSystems, not forAllDevSystems: the only app records a Hyprland
      # session with wf-recorder, and neither it nor hypr-vogix builds on darwin.
      # Exposing it there made `nix flake check` fail on this flake's own output.
      apps = forAllSystems (system:
        let
          pkgs = import nixpkgs {
            inherit system;
            overlays = [ inputs.hypr-vogix.overlays.default ];
            config.allowUnfreePredicate = pkg: lib.getName pkg == "hypr-vogix";
          };
          demo = pkgs.writeShellApplication {
            name = "demo-hypr-vogix";
            runtimeInputs = [ pkgs.wf-recorder pkgs.hypr-vogix pkgs.ffmpeg ];
            text = builtins.readFile ./scripts/demo-hypr-vogix.sh;
          };
        in
        {
          demo-hypr-vogix = {
            type = "app";
            program = "${demo}/bin/demo-hypr-vogix";
          };
        }
      );
    };
}
