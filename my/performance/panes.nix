# panes.slice: one memory budget for every terminal pane (PANES1, from yoga's
# 369e510). herdr starts each pane in a scope of its own under it
# (my/users/apps/multiplexers/herdr/pane.nix). Same shape as runs.nix: MemoryMax
# and no swap, declared only when a budget is set. Unlike runs.slice it stays
# under systemd-oomd, which then takes one pane's scope, not every pane.
{ config, lib, ... }:

let
  cfg = config.my.performance.panes;
in
{
  config = lib.mkIf (cfg.budget != null) {
    systemd.user.slices.panes = {
      description = "Memory budget shared by every terminal pane";
      sliceConfig = {
        MemoryMax = cfg.budget;
        MemorySwapMax = 0;
      };
    };
  };
}
