# LD2d: slow disks and the dirty-page limits.
# - my/performance owns vm.dirty_* (by sysctl, 8/3, default.nix); a limit set anywhere else, or on
#   the kernel command line, is refused.
# - writebackLimits: a slow filesystem's dirty data is held to a limit of its own, so its backlog
#   can't fill the system's shared limit and stall writes to every other disk. A oneshot bound to
#   the mount (event-driven: it runs when the filesystem is mounted) sets its bdi.
# - Nix builds in an explicit build-dir on the store's disk, and no build path is on such a disk.
{ config, lib, options, pkgs, utils, ... }:

let
  cfg = config.my.performance;
  limitKeys = [ "vm.dirty_ratio" "vm.dirty_background_ratio" "vm.dirty_bytes" "vm.dirty_background_bytes" ];
  # The module system names an imported directory's default.nix by the directory.
  owned = file: lib.hasSuffix "/my/performance" file || lib.hasSuffix "/my/performance/default.nix" file;
  elsewhere = lib.filter
    (d: !(owned d.file) && lib.any (k: d.value ? ${k}) limitKeys)
    options.boot.kernel.sysctl.definitionsWithLocations;

  mountOf = uuid:
    lib.findFirst (fs: lib.elem (fs.device or "") [ "/dev/disk/by-uuid/${uuid}" "UUID=${uuid}" ]) null
      (lib.attrValues config.fileSystems);
  limited = lib.filter (l: l.mount != null) (map (l: l // { mount = mountOf l.filesystemUuid; }) cfg.writebackLimits);
  under = mp: p: p == mp || lib.hasPrefix "${lib.removeSuffix "/" mp}/" p;
  buildPlaces = [ "/nix/store" config.nix.settings.build-dir ] ++ cfg.buildPaths;
  onLimited = lib.filter (p: lib.any (l: under l.mount.mountPoint p) limited) buildPlaces;
in
{
  config = lib.mkMerge [
    {
      assertions = [
        {
          assertion = elsewhere == [ ];
          message = "vm.dirty_* limits are my/performance's (by sysctl): set here too by ${lib.concatMapStringsSep ", " (d: d.file) elsewhere}.";
        }
        {
          assertion = !(lib.any (p: lib.hasInfix "vm.dirty" p) config.boot.kernelParams);
          message = "vm.dirty_* on the kernel command line: the limits are my/performance's, by sysctl.";
        }
        {
          assertion = onLimited == [ ];
          message = "my.performance.buildPaths, Nix's build-dir or the store is on a writebackLimits filesystem: ${lib.concatStringsSep ", " onLimited}. Builds write only to the fast disks.";
        }
      ] ++ map
        (l: {
          assertion = mountOf l.filesystemUuid != null;
          message = "my.performance.writebackLimits: no fileSystems entry has device /dev/disk/by-uuid/${l.filesystemUuid}.";
        })
        cfg.writebackLimits;

      # Builds write on the store's disk, in a dir of their own (Nix 2.35 leaves it unset).
      nix.settings.build-dir = lib.mkDefault "/nix/var/nix/builds";
      systemd.tmpfiles.rules = [ "d ${config.nix.settings.build-dir} 0755 root root -" ];
    }

    {
      systemd.services = lib.listToAttrs (map
        (l:
          let
            mp = l.mount.mountPoint;
            unit = "${utils.escapeSystemdPath mp}.mount";
          in
          lib.nameValuePair "writeback-limit-${utils.escapeSystemdPath mp}" {
            description = "Dirty-data limit for ${mp} (its own writeback, LD2d)";
            after = [ unit ];
            bindsTo = [ unit ];
            wantedBy = [ unit ];
            serviceConfig = { Type = "oneshot"; RemainAfterExit = true; };
            path = [ pkgs.coreutils ];
            script = ''
              uuid=${l.filesystemUuid}
              if [ ${lib.escapeShellArg (l.mount.fsType or "")} = btrfs ]; then
                bdi=$(readlink -f "/sys/fs/btrfs/$uuid/bdi")
              else
                dev=$(readlink -f "/sys/class/block/$(basename "$(readlink -f "/dev/disk/by-uuid/$uuid")")")
                if [ -e "$dev/bdi" ]; then bdi=$(readlink -f "$dev/bdi"); else bdi=$(readlink -f "$dev/../bdi"); fi
              fi
              echo ${toString (l.maxMebibytes * 1048576)} > "$bdi/max_bytes"
              echo ${if l.strict then "1" else "0"} > "$bdi/strict_limit"
              echo "writeback-limit: ${mp} ($bdi): max_bytes=$(cat "$bdi/max_bytes") strict_limit=$(cat "$bdi/strict_limit")"
            '';
          })
        limited);
    }
  ];
}
