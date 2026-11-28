{
  lib,
  fetchurl,
  vscode-utils,
  pyrefly,
}:

vscode-utils.buildVscodeExtension {
  pname = "meta-pyrefly";
  version = "1.3.2";
  vscodeExtPublisher = "meta";
  vscodeExtName = "pyrefly";
  vscodeExtUniqueId = "meta.pyrefly";

  src = fetchurl {
    url = "https://open-vsx.org/api/meta/pyrefly/linux-x64/1.3.2/file/meta.pyrefly-1.3.2@linux-x64.vsix";
    hash = "sha256-VB9m2KjrqyxrUthJQVX6S6X/72LqXlw/ynysAHVyNBc=";
  };

  # Keep the extension's standard launch path, using the NixOS-native server.
  postInstall = ''
    rm "$out/$installPrefix/bin/pyrefly"
    ln -s ${lib.getExe pyrefly} "$out/$installPrefix/bin/pyrefly"
  '';

  meta = {
    description = "Python language support powered by Pyrefly";
    homepage = "https://pyrefly.org";
    license = lib.licenses.mit;
    platforms = [ "x86_64-linux" ];
  };
}
