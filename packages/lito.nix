{
  autoPatchelfHook,
  fetchurl,
  lib,
  openssl,
  stdenv,
  zstd,
}:

stdenv.mkDerivation rec {
  pname = "lito";
  version = "0.8.15";

  src = fetchurl {
    url = "https://github.com/litocpp/lito/releases/download/v${version}/lito-v${version}-linux-x86_64.tar.gz";
    hash = "sha256-fwwwt6tzbgKiC3g9ZTTTit+FikBceE+Xm4XuJE3rfUw=";
  };

  nativeBuildInputs = [ autoPatchelfHook ];

  buildInputs = [
    openssl
    stdenv.cc.cc.lib
    zstd
  ];

  installPhase = ''
    runHook preInstall
    mkdir -p "$out"
    cp -r bin share "$out/"
    runHook postInstall
  '';

  meta = {
    description = "Module-first C++ builder";
    homepage = "https://github.com/litocpp/lito";
    license = with lib.licenses; [
      mit
      asl20
    ];
    mainProgram = "lito";
    platforms = [ "x86_64-linux" ];
  };
}
