#!/usr/bin/env bash
# PP1: the pre-push guard checks the commit being pushed, not the working tree.
# Feeds a hook the stdin git gives it for `git push origin HEAD~1:master`, with
# nix and check-hosts.sh stubbed to record what they were asked to check, and
# asserts that tree is HEAD~1's. Builds nothing.
#
#   tests/pre-push-hook.sh [hook]   (default: scripts/pre-push)
set -eu
top=$(git rev-parse --show-toplevel)
hook=${1:-$top/scripts/pre-push}
sha=$(git -C "$top" rev-parse HEAD~1)
# PP1c: the push carries HEAD~2 and HEAD~1 over a remote at HEAD~3.
mid=$(git -C "$top" rev-parse HEAD~2)
base=$(git -C "$top" rev-parse HEAD~3)
probe=$(git -C "$top" diff --name-only HEAD~1 HEAD | head -1)
[ -n "$probe" ] || {
  echo "FAIL: HEAD~1 and HEAD have the same tree; no probe file"
  exit 1
}

scratch=$(mktemp -d "$HOME/Code/logger/.build/mynixos/pre-push-test.XXXXXX")
trap 'rm -rf "$scratch"' EXIT
mkdir -p "$scratch/bin" "$scratch/Code/logger/flake/scripts"
cat >"$scratch/bin/nix" <<EOF
#!/usr/bin/env bash
echo "\$*" >> "$scratch/nix.log"
case "\$1" in eval) echo true ;; esac
exit 0
EOF
# Where both hooks look for it: $HOME/Code/logger/flake (HOME is the scratch).
cat >"$scratch/Code/logger/flake/scripts/check-hosts.sh" <<EOF
echo "\$1" >> "$scratch/checked"
EOF
chmod +x "$scratch/bin/nix"

# Run from the shared checkout, where HEAD and the working tree are not HEAD~1.
(cd "$top" && echo "refs/heads/master $sha refs/heads/master $base" |
  PATH="$scratch/bin:$PATH" HOME="$scratch" \
    PRE_PUSH_EXPORTS="$scratch/exports" bash "$hook" 2>"$scratch/hook.log") ||
  {
    echo "FAIL: the hook refused"
    cat "$scratch/hook.log"
    exit 1
  }

# Every commit in the range is checked, oldest first, and nothing outside it.
[ "$(cat "$scratch/checked" 2>/dev/null)" = "$scratch/exports/$mid
$scratch/exports/$sha" ] || {
  echo "FAIL: the hosts were not checked at exactly HEAD~2 then HEAD~1: $(cat "$scratch/checked" 2>/dev/null | tr '\n' ' ')"
  exit 1
}
grep -q "^flake check git+file://$top?rev=$mid$" "$scratch/nix.log" ||
  {
    echo "FAIL: no flake check of HEAD~2, inside the pushed range"
    exit 1
  }
checked=$(tail -1 "$scratch/checked")
[ -n "$checked" ] || {
  echo "FAIL: check-hosts.sh never ran"
  exit 1
}
if ! git -C "$top" show "$sha:$probe" | cmp -s - "$checked/$probe"; then
  echo "FAIL: the hosts were checked against $checked, not the pushed commit ($probe differs from HEAD~1's)"
  exit 1
fi
# PP1d: the hosts' builds are check-hosts.sh's (flake bf94bda builds
# ads-dev1, yoga and skyspy-dev); the guard builds no host of its own.
if grep -q "build .*nixosConfigurations" "$scratch/nix.log"; then
  echo "FAIL: the guard still builds a host itself: $(grep "nixosConfigurations" "$scratch/nix.log" | head -1)"
  exit 1
fi
# PP1b: the pushed commit's own flake check runs, at that exact commit, and
# leaves a per-sha log whose first line is the command it ran.
grep -q "^flake check git+file://$top?rev=$sha$" "$scratch/nix.log" ||
  {
    echo "FAIL: no nix flake check of the pushed commit"
    exit 1
  }
log="$scratch/exports/$sha.check.log"
[ -f "$log" ] || {
  echo "FAIL: no per-sha flake check log ($log)"
  exit 1
}
head -1 "$log" | grep -q "nix flake check git+file://$top?rev=$sha" ||
  {
    echo "FAIL: the log's first line is not the command: $(head -1 "$log")"
    exit 1
  }
echo "PASS: pre-push-hook"
