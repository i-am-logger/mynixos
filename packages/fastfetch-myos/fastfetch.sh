#!/usr/bin/env bash
# fastfetch with the m'yos logo: the image where the terminal can draw one, the ASCII mark where not.
#
# fastfetch sizes an image logo from the terminal's cell size in pixels. Where it can't learn that
# size it doesn't fall back to text: it prints the PNG's bytes. So the image is used only when the
# terminal answers CSI 14 t (its text area in pixels) within 0.2 s, as kitty, foot, ghostty,
# wezterm, vte and baud do; a terminal that doesn't answer (the Linux console, a pipe, a file) gets
# the ASCII mark. Arguments pass through, so `--logo` on the command line still wins.

ascii=(--logo-type file --logo @ascii@)

if [ -t 0 ] && [ -t 1 ]; then
  saved=$(@stty@ -g)
  @stty@ -echo -icanon
  printf '\033[14t' >/dev/tty
  # The answer is ESC [ 4 ; height ; width t; no answer in 0.2 s leaves reply empty
  IFS=';' read -r -t 0.2 -d t -a reply </dev/tty
  @stty@ "$saved"
  if [ "${reply[2]:-0}" -gt 0 ] 2>/dev/null; then
    exec @fastfetch@ "$@"
  fi
fi

exec @fastfetch@ "${ascii[@]}" "$@"
