{ callPackage }:

let
  lito = callPackage ./lito.nix { };
  open-wallpaper-engine = callPackage ./open-wallpaper-engine.nix { inherit lito; };
in
{
  ab-download-manager = callPackage ./ab-download-manager.nix { };
  clice = callPackage ./clice.nix { };
  inherit lito open-wallpaper-engine;
  personal-fonts = callPackage ./personal-fonts { };
  plangothic = callPackage ./plangothic.nix { };
  waywallen = callPackage ./waywallen.nix { inherit open-wallpaper-engine; };
  windows10-wallpaper = callPackage ./windows10-wallpaper.nix { };
  wpsoffice = callPackage ./wpsoffice.nix { };
  vscode-pyrefly = callPackage ./vscode-pyrefly.nix { };
}
