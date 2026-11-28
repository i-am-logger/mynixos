# Inputs are pinned by tag, never by branch (docs/nix-rules.md rule 10; MN1).
# Every direct input's flake.lock `original` must name a version tag
# (v1.2, vogix-v0.16.1) or carry a rev; naming no ref follows a branch. The one exception is
# nixpkgs on its nixos-unstable channel, the fleet's chosen nixpkgs (rule 11).
{ lib, nixpkgs, system, ... }:

let
  pkgs = nixpkgs.legacyPackages.${system};
  lock = builtins.fromJSON (builtins.readFile ../flake.lock);
  branchAllowed = { nixpkgs = "nixos-unstable"; };
  isTag = ref: builtins.match "([a-z-]*-)?v?[0-9]+[.][0-9]+.*" ref != null;
  pinnedByBranch = lib.filterAttrs
    (input: node:
      let o = lock.nodes.${node}.original or { }; in
      # No ref follows the default branch, which is a branch too (MN2).
      !(o ? rev) && (if o ? ref then !(isTag o.ref) && (branchAllowed.${input} or null) != o.ref else true))
    lock.nodes.root.inputs;
in
{
  input-pins =
    if pinnedByBranch != { }
    then
      builtins.throw
        ("FAIL: input-pins -- pinned by a branch: "
          + lib.concatStringsSep ", " (lib.mapAttrsToList (i: n: "${i} (${lock.nodes.${n}.original.ref})") pinnedByBranch))
    else pkgs.runCommand "input-pins" { } "echo PASS: input-pins; touch $out";
}
