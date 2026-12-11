{
  appimageTools,
  fetchurl,
  lib,
}:

let
  pname = "waywallen";
  version = "0.6.3";
  desktopId = "org.waywallen.waywallen";
  src = fetchurl {
    url = "https://github.com/waywallen/waywallen/releases/download/v${version}/waywallen-${version}-x86_64.AppImage";
    hash = "sha256-FIz/rGp0Tnso59QhrJoGkoOicMpfVlI2WFUUmwDCojg=";
  };
  appimage = appimageTools.extract { inherit pname version src; };
in
appimageTools.wrapType2 {
  inherit pname version src;

  extraPkgs = pkgs: [ pkgs.libva ];

  extraInstallCommands = ''
    install -Dm644 ${appimage}/${desktopId}.desktop "$out/share/applications/${desktopId}.desktop"
    substituteInPlace "$out/share/applications/${desktopId}.desktop" \
      --replace-fail 'Exec=waywallen' "Exec=$out/bin/waywallen"
    install -Dm644 ${appimage}/${desktopId}.svg "$out/share/icons/hicolor/scalable/apps/${desktopId}.svg"
  '';

  meta = {
    description = "Dynamic wallpaper manager for Linux desktops";
    homepage = "https://github.com/waywallen/waywallen";
    license = lib.licenses.mit;
    mainProgram = "waywallen";
    platforms = [ "x86_64-linux" ];
  };
}
