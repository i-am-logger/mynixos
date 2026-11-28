# The command herdr starts for each new pane on Linux: the user's shell in a
# systemd scope of its own, under the user manager's panes.slice.
#
# A pane is then one leaf cgroup. A runaway in it is killed inside panes.slice,
# or its scope alone by systemd-oomd, and the other panes and the desktop
# session keep running; panes.slice's bound is my.performance.panes.
#
# `systemd-run --scope` registers the scope for its own process and execs the
# shell in place, so the shell keeps herdr's environment (HERDR_PANE_ID and the
# rest), its terminal, and herdr as its parent. `--expand-environment=no`
# passes the shell's arguments through unexpanded. `--send-sighup` ends the
# shell when the scope stops, as logind does for a login session: an
# interactive shell ignores SIGTERM, and the stop would otherwise wait out its
# timeout before killing it. `OOMPolicy=continue` keeps the pane when the kernel
# kills one of its processes, as an ordinary terminal does, where a scope's
# default stops the whole pane.
#
# herdr closes a pane as soon as its process exits. So a pane whose user
# manager does not answer says so and waits for Enter instead of starting a
# shell outside panes.slice.
{ lib, pkgs }:

# The user's declared shell, or null for $SHELL as herdr itself would use.
shell:

pkgs.writeShellScript "herdr-pane" ''
  if ! ${pkgs.systemd}/bin/systemctl --user --quiet show --property=Version >/dev/null; then
    printf '%s\n' \
      "herdr pane: the user service manager does not answer, so this pane cannot run in panes.slice." \
      "No shell was started. Press Enter to close the pane." >&2
    read -r _
    exit 1
  fi
  exec ${pkgs.systemd}/bin/systemd-run --user --scope --quiet --collect --send-sighup \
    --property=OOMPolicy=continue --slice=panes.slice --expand-environment=no \
    --description="herdr pane ''${HERDR_PANE_ID-}" \
    -- ${if shell != null then lib.escapeShellArg shell else ''"''${SHELL:-/bin/sh}"''} "$@"
''
