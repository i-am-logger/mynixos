# sgdisk flushes its own disk or image with fsync() instead of a global sync(), and skips BLKRRPART
# on an image file (decisions/0280, LD2s; operating-system-silicon's patch, LD2b). sync(2) writes
# back every disk on the machine, so a VM image build's sgdisk waited on, and stalled, a slow
# disk it never touches (66 s next to a 64 MB dirty one). Upstream text:
# .build/operating-system-silicon/ld2b/gptfdisk-upstream.patch. DROP when gptfdisk does the same.
_final: prev: {
  gptfdisk = prev.gptfdisk.overrideAttrs (old: {
    patches = (old.patches or [ ]) ++ [ ./gptfdisk-linux-fsync.patch ];
  });
}
