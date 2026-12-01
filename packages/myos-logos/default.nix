# myos-logos — the m'yos and m'yos Labs marks, installed where desktops and tools look for them.
#
# The SVGs are the brand's own (github.com/i-am-logger/myos-labs, tools/brand.py), cropped to the
# ink. They follow prefers-color-scheme where the renderer supports it; renderers that don't (icon
# loaders, rsvg) draw the light colours, which read on light and dark grounds alike.
#
#   share/icons/hicolor/scalable/apps/{myos,myos-labs}.svg   icon theme
#   share/pixmaps/{myos,myos-labs}.svg                       legacy lookup
#   share/myos/logos/{myos,myos-labs}.{svg,png,txt}          for tools: PNG for image logos
#                                                            (fastfetch), ASCII for terminals
#                                                            that can't draw one
{ stdenvNoCC
, librsvg
}:

stdenvNoCC.mkDerivation {
  pname = "myos-logos";
  version = "1.0.0";

  src = ../../assets/logos;

  nativeBuildInputs = [ librsvg ];

  dontConfigure = true;

  buildPhase = ''
    runHook preBuild
    for mark in myos myos-labs; do
      rsvg-convert --width 640 --keep-aspect-ratio "$mark.svg" --output "$mark.png"
    done
    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall
    for mark in myos myos-labs; do
      install -Dm644 "$mark.svg" "$out/share/icons/hicolor/scalable/apps/$mark.svg"
      install -Dm644 "$mark.svg" "$out/share/pixmaps/$mark.svg"
      install -Dm644 -t "$out/share/myos/logos" "$mark.svg" "$mark.png" "$mark.txt"
    done
    runHook postInstall
  '';
}
