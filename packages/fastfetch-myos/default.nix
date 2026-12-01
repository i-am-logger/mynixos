# fastfetch-myos — fastfetch, with the m'yos ASCII logo wherever an image logo can't be drawn.
#
# The config (my/users/apps/system-info/fastfetch) points the logo at myos-logos' PNG with type
# "auto": fastfetch draws it through kitty graphics where the terminal speaks them, and through
# chafa everywhere else. Both need the terminal's cell size in pixels, and without it fastfetch
# prints the PNG's bytes as text. fastfetch.sh asks the terminal first and hands fastfetch the
# ASCII mark when there's no answer (see its header).
{ stdenvNoCC
, callPackage
, bash
, coreutils
, fastfetch
}:

let
  myos-logos = callPackage ../myos-logos { };
in
stdenvNoCC.mkDerivation {
  pname = "fastfetch-myos";
  inherit (fastfetch) version;

  dontUnpack = true;

  installPhase = ''
    runHook preInstall
    install -Dm755 ${./fastfetch.sh} "$out/bin/fastfetch"
    substituteInPlace "$out/bin/fastfetch" \
      --replace-fail "#!/usr/bin/env bash" "#!${bash}/bin/bash" \
      --subst-var-by stty ${coreutils}/bin/stty \
      --subst-var-by fastfetch ${fastfetch}/bin/fastfetch \
      --subst-var-by ascii ${myos-logos}/share/myos/logos/myos.txt
    # man page and shell completions stay fastfetch's own
    ln -s ${fastfetch}/share "$out/share"
    runHook postInstall
  '';

  meta = {
    inherit (fastfetch.meta) homepage license platforms;
    description = "fastfetch with the m'yos logo, and its ASCII mark where an image cannot be drawn";
    mainProgram = "fastfetch";
  };
}
