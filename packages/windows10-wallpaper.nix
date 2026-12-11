{
  fetchurl,
  lib,
  stdenvNoCC,
}:

stdenvNoCC.mkDerivation (finalAttrs: {
  pname = "windows10-wallpaper";
  version = "1507";

  src = fetchurl {
    url = "https://static.wikitide.net/windowswallpaperwiki/5/57/Img0_3840x2160.jpg";
    hash = "sha256-9VezLiUehyZzftuINpxdVBvy8QL2V/2t05sxaDeEkSQ=";
  };

  dontUnpack = true;
  dontConfigure = true;
  dontBuild = true;
  preferLocalBuild = true;

  installPhase = ''
    runHook preInstall

    install -Dm644 "$src" "$out/share/backgrounds/windows10/hero-3840x2160.jpg"

    runHook postInstall
  '';

  passthru.filePath = "${finalAttrs.finalPackage}/share/backgrounds/windows10/hero-3840x2160.jpg";

  meta = {
    description = "Official 4K Windows 10 Hero default wallpaper (1507-1809)";
    homepage = "https://windowswallpaper.miraheze.org/wiki/Img0_(Windows_10)";
    license = lib.licenses.unfree;
    platforms = lib.platforms.all;
  };
})
