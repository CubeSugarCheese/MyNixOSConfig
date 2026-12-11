{
  appimageTools,
  fetchurl,
  lib,
  open-wallpaper-engine,
  writeShellScript,
}:

let
  pname = "waywallen";
  version = "0.6.3";
  desktopId = "org.waywallen.waywallen";
  src = fetchurl {
    url = "https://github.com/waywallen/waywallen/releases/download/v${version}/waywallen-${version}-x86_64.AppImage";
    hash = "sha256-FIz/rGp0Tnso59QhrJoGkoOicMpfVlI2WFUUmwDCojg=";
  };

  webHelper = writeShellScript "waywallen-web-helper" ''
    export GIO_EXTRA_MODULES="/usr/lib64/gio/modules''${GIO_EXTRA_MODULES:+:$GIO_EXTRA_MODULES}"
    # The WebKit login window cannot initialize GBM/EGL on this NVIDIA X11 setup.
    export WEBKIT_DISABLE_DMABUF_RENDERER="''${WEBKIT_DISABLE_DMABUF_RENDERER:-1}"

    # Give the nested WebKit sandbox a store path to the NixOS system fonts.
    if [ -z "''${FONTCONFIG_FILE:-}" ] && [ -r /etc/fonts/conf.d/00-nixos-cache.conf ]; then
      export FONTCONFIG_FILE="$(readlink -f /etc/fonts/conf.d/00-nixos-cache.conf)"
    fi

    exec "''${0%/*}/.waywallen-web-helper" "$@"
  '';

  appimage = appimageTools.extract {
    inherit pname version src;
    postExtract = ''
      mv "$out/usr/bin/waywallen-web-helper" "$out/usr/bin/.waywallen-web-helper"
      install -m755 ${webHelper} "$out/usr/bin/waywallen-web-helper"
      ln -s ${open-wallpaper-engine}/share/waywallen/plugins/org.waywallen.open-wallpaper-engine \
        "$out/usr/share/waywallen/plugins/org.waywallen.open-wallpaper-engine"
    '';
  };
in
appimageTools.wrapAppImage {
  inherit pname version;
  contents = appimage;
  passthru = { inherit open-wallpaper-engine src; };

  extraPkgs =
    pkgs: with pkgs; [
      glib-networking
      gtk4
      libva
      lz4
      webkitgtk_6_0
    ];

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
