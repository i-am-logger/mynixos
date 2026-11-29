{ lib, ... }:

{
  performance = lib.mkOption {
    description = "Performance optimizations (kernel tunables, zram, vmtouch)";
    default = { };
    type = lib.types.submodule {
      options = {
        enable = lib.mkEnableOption "performance optimizations";

        zramPercent = lib.mkOption {
          type = lib.types.ints.between 0 100;
          default = 15;
          description = "Percentage of RAM to use for zram compressed swap";
        };

        vmtouchCache = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = "Enable vmtouch RAM caching for system closure";
        };

        runs.budget = lib.mkOption {
          type = lib.types.nullOr (lib.types.strMatching "[0-9]+[KMGT]?");
          default = null;
          example = "128G";
          description = ''
            MemoryMax of every user's runs.slice, with no swap: the memory all
            of releasable's runs share (its nixosModules.runs contract, option
            releasable.runs.budget), and the slice baud's scripts/bounded
            scopes go in. Its own switch, independent of `enable`. null
            declares no runs.slice, and releasable then refuses every run.
            Sized per host from its RAM, so mynixos sets no default.
          '';
        };

        desktop = {
          enable = lib.mkEnableOption ''
            the desktop's CPU priority under build load (LD2e, research/LD1.md): every login
            scope (session-*.scope: Hyprland and what it runs) and each user's desktop.slice
            (vogix-desktop, vogix-input, the audio services) at CPUWeight 10000 and IOWeight
            1000, and the build groups (panes.slice, runs.slice, release-slot-*, nix-daemon) at
            CPUWeight=idle, which runs only when nothing else wants the CPU. timing.slice keeps
            normal weight for timed runs. It reaches ssh logins too, so run nothing heavy there
          '';
          allowedCPUs = lib.mkOption {
            type = lib.types.nullOr (lib.types.strMatching "[0-9]+(-[0-9]+)?(,[0-9]+(-[0-9]+)?)*");
            default = null;
            example = "0-7,64-71";
            description = ''
              CPUs the login scopes and desktop.slice run on (systemd AllowedCPUs), for a
              host whose desktop belongs on one CPU complex. Not exclusive: idle builds may
              still run there. null pins nothing.
            '';
          };
        };

        panes.budget = lib.mkOption {
          type = lib.types.nullOr (lib.types.strMatching "[0-9]+[KMGT]?");
          default = null;
          example = "32G";
          description = ''
            MemoryMax of every user's panes.slice, with no swap: the memory all
            terminal panes share. On Linux herdr starts each pane in a scope of
            its own under panes.slice, so the kernel ends a pane's runaway
            inside the slice while the desktop session and the other panes
            keep running. null declares no panes.slice (each pane still gets
            its scope). Its own switch, independent of `enable`.
          '';
        };
      };
    };
  };
}
