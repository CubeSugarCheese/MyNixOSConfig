{
  alsa-lib,
  at-spi2-atk,
  at-spi2-core,
  autoPatchelfHook,
  bzip2,
  cacert,
  cairo,
  cmake,
  cups,
  curl,
  dav1d,
  dbus,
  expat,
  fetchFromGitHub,
  ffmpeg_7,
  fontconfig,
  freetype,
  git,
  glib,
  glslang,
  gnutar,
  gtk3,
  gzip,
  harfbuzz,
  lib,
  libdrm,
  libgbm,
  libglvnd,
  libjxl,
  libpulseaudio,
  libva,
  libx11,
  libxcb,
  libxcb-keysyms,
  libxcomposite,
  libxcursor,
  libxdamage,
  libxext,
  libxfixes,
  libxi,
  libxkbcommon,
  libxrandr,
  libxrender,
  libxscrnsaver,
  libxtst,
  lito,
  llvmPackages_22,
  lz4,
  nasm,
  ninja,
  nspr,
  nss,
  openal,
  pango,
  pipewire,
  pkg-config,
  python3,
  runCommand,
  unzip,
  vulkan-headers,
  vulkan-loader,
  wayland,
  wayland-scanner,
  xz,
  zlib,
  zstd,
}:

let
  stdenv = llvmPackages_22.stdenv;

  version = "0.4.3-git.20261208";
  rev = "612ee850d1317d2a2ec5da88bebcfdb143428c04";

  src = fetchFromGitHub {
    owner = "waywallen";
    repo = "open-wallpaper-engine";
    inherit rev;
    hash = "sha256-L27tw0zIWtDPlMvY0zpMchsvhkqc50rg/OcHadJsBLM=";
  };

  waywallenVersion = "0.6.3";
  waywallenSrc = fetchFromGitHub {
    owner = "waywallen";
    repo = "waywallen";
    rev = "a433861a0e552148875feef73e664797cbc379be";
    hash = "sha256-pF7xC+Vdcz/6rURiIqR1Bz4Q9QjPD2Tv/hp4VRRBSoQ=";
  };

  waywallenBridge = stdenv.mkDerivation {
    pname = "waywallen-bridge";
    version = waywallenVersion;
    src = waywallenSrc;

    nativeBuildInputs = [ pkg-config ];
    buildInputs = [
      libdrm
      libgbm
      libglvnd
      vulkan-headers
    ];

    buildPhase = ''
      runHook preBuild
      cd bridge
      "$CC" -std=c99 -O2 -fPIC -shared -D_GNU_SOURCE \
        -Iinclude -Isrc $(pkg-config --cflags gbm) \
        src/bridge.c \
        src/drm_fourcc.c \
        src/ipc_v3.c \
        src/probe_egl.c \
        src/probe_vk.c \
        src/sync_release.c \
        src/pool.c \
        src/pool_egl_gbm.c \
        src/pool_vulkan.c \
        -Wl,--version-script=waywallen-bridge.map \
        -Wl,-soname,libwaywallen-bridge.so \
        $(pkg-config --libs gbm) -lpthread -ldl \
        -o libwaywallen-bridge.so
      runHook postBuild
    '';

    installPhase = ''
      runHook preInstall
      mkdir -p "$out/lib/pkgconfig" "$out/include/waywallen-bridge"
      install -Dm755 libwaywallen-bridge.so "$out/lib/libwaywallen-bridge.so"
      cp include/waywallen-bridge/*.h "$out/include/waywallen-bridge/"
      cat > "$out/lib/pkgconfig/waywallen-bridge.pc" <<EOF
      prefix=$out
      libdir=\''${prefix}/lib
      includedir=\''${prefix}/include

      Name: waywallen-bridge
      Description: C library for renderer subprocesses to talk to the waywallen daemon
      Version: ${waywallenVersion}
      Requires: gbm
      Libs: -L\''${libdir} -lwaywallen-bridge
      Cflags: -I\''${includedir}
      EOF
      runHook postInstall
    '';
  };

  clangScanDeps = runCommand "clang-scan-deps-22" { } ''
    mkdir -p "$out/bin"
    cat > "$out/bin/clang-scan-deps" <<'EOF'
    #!${stdenv.shell}
    set -euo pipefail
    real="${llvmPackages_22.clang-unwrapped}/bin/clang-scan-deps"
    cc="${stdenv.cc}"

    extra=()
    for f in "$cc/nix-support/cc-cflags" "$cc/nix-support/libcxx-cxxflags" "$cc/nix-support/libc-cflags"; do
      if [ -r "$f" ]; then
        read -r -a words < "$f" || true
        extra+=("''${words[@]}")
      fi
    done
    if [ -n "''${NIX_CFLAGS_COMPILE:-}" ]; then
      read -r -a nix_flags <<< "$NIX_CFLAGS_COMPILE"
      i=0
      while [ "$i" -lt "''${#nix_flags[@]}" ]; do
        flag="''${nix_flags[$i]}"
        case "$flag" in
          -isystem|-idirafter|-iquote|-I)
            if [ $((i + 1)) -lt "''${#nix_flags[@]}" ]; then
              extra+=("$flag" "''${nix_flags[$((i + 1))]}")
              i=$((i + 2))
              continue
            fi
            ;;
          -isystem*|-idirafter*|-iquote*|-I*)
            extra+=("$flag")
            ;;
        esac
        i=$((i + 1))
      done
    fi

    before=()
    after=()
    seen_sep=0
    seen_compiler=0
    for arg in "$@"; do
      if [ "$seen_sep" -eq 0 ]; then
        before+=("$arg")
        if [ "$arg" = "--" ]; then
          seen_sep=1
        fi
      elif [ "$seen_compiler" -eq 0 ]; then
        before+=("$arg")
        seen_compiler=1
      else
        after+=("$arg")
      fi
    done

    if [ "$seen_compiler" -eq 1 ]; then
      exec "$real" "''${before[@]}" "''${extra[@]}" "''${after[@]}"
    else
      exec "$real" "$@"
    fi
    EOF
    chmod +x "$out/bin/clang-scan-deps"
  '';

  sourceBundle = stdenv.mkDerivation {
    pname = "open-wallpaper-engine-source-bundle";
    inherit version src;

    nativeBuildInputs = [
      bzip2
      cacert
      curl
      git
      gnutar
      gzip
      lito
      python3
      unzip
      xz
      zstd
    ];

    outputHashMode = "recursive";
    outputHashAlgo = "sha256";
    outputHash = "sha256-dY7wCc6mJnoo6RkkZdPf1fxB4+XZqsApikaCnCxb7+A=";

    SSL_CERT_FILE = "${cacert}/etc/ssl/certs/ca-bundle.crt";
    GIT_SSL_CAINFO = "${cacert}/etc/ssl/certs/ca-bundle.crt";

    dontConfigure = true;
    dontFixup = true;

    buildPhase = ''
      runHook preBuild
      export HOME="$TMPDIR/home"
      export XDG_CACHE_HOME="$TMPDIR/cache"
      export XDG_DATA_HOME="$TMPDIR/data"
      mkdir -p "$HOME" "$XDG_CACHE_HOME" "$XDG_DATA_HOME"

      # lito 0.8.15 write_source_bundle reads cached Registry index entries offline,
      # which a locked fetch alone does not populate. Warm the index cache for the
      # exact Registry versions pinned in lito.lock without moving git dependencies.
      mkdir -p "$TMPDIR/warm-registry/src"
      printf 'export module warm;\n' > "$TMPDIR/warm-registry/src/lib.cppm"
      python3 - lito.lock "$TMPDIR/warm-registry/lito.toml" <<'PY'
      import sys, tomllib
      lock = tomllib.loads(open(sys.argv[1]).read())
      lines = [
          "[package]",
          'name = "warm-registry"',
          'version = "0.1.0"',
          "",
          "[lib]",
          'name = "warm"',
          'module = "warm"',
          "",
          "[dependencies]",
      ]
      seen = set()
      for pkg in lock.get("packages", []):
          if pkg.get("source", "").startswith("registry+"):
              key = (pkg["name"], pkg["version"])
              if key in seen:
                  continue
              seen.add(key)
              lines.append(f'{pkg["name"]} = {{ version = "={pkg["version"]}" }}')
      open(sys.argv[2], "w").write("\n".join(lines) + "\n")
      PY
      lito -C "$TMPDIR/warm-registry" fetch --no-config

      lito fetch \
        --locked \
        --all-features \
        --no-config \
        --output "$out"

      # Replace .git directories with a deterministic minimal stub (only HEAD is
      # needed for `git rev-parse --verify HEAD`), and strip HTTP ETags.
      for repo in "$out"/v1/git/*; do
        if [ -d "$repo/.git" ]; then
          head_rev="$(git -C "$repo" rev-parse --verify HEAD)"
          rm -rf "$repo/.git"
          mkdir -p "$repo/.git/objects" "$repo/.git/refs"
          printf '%s\n' "$head_rev" > "$repo/.git/HEAD"
        fi
      done
      python3 - "$out/v1/registry/index" <<'PY'
      import json, pathlib, sys
      root = pathlib.Path(sys.argv[1])
      if root.exists():
          for p in sorted(root.rglob("*.json")):
              doc = json.loads(p.read_text())
              if "etag" in doc:
                  doc["etag"] = None
                  p.write_text(json.dumps(doc, sort_keys=True) + "\n")
      PY
      runHook postBuild
    '';

    installPhase = ''
      runHook preInstall
      runHook postInstall
    '';
  };
in
stdenv.mkDerivation {
  pname = "open-wallpaper-engine";
  inherit version src;

  nativeBuildInputs = [
    autoPatchelfHook
    clangScanDeps
    cmake
    git
    glslang
    lito
    llvmPackages_22.lld
    llvmPackages_22.llvm
    nasm
    ninja
    pkg-config
    python3
    wayland-scanner
  ];

  buildInputs = [
    alsa-lib
    at-spi2-atk
    at-spi2-core
    cairo
    cups
    dav1d
    dbus
    expat
    ffmpeg_7
    fontconfig
    freetype
    glib
    gtk3
    harfbuzz
    libdrm
    libgbm
    libglvnd
    libjxl
    libpulseaudio
    libva
    libxkbcommon
    lz4
    nspr
    nss
    openal
    pango
    pipewire
    stdenv.cc.cc.lib
    vulkan-headers
    vulkan-loader
    wayland
    waywallenBridge
    libx11
    libxscrnsaver
    libxcomposite
    libxcursor
    libxdamage
    libxext
    libxfixes
    libxi
    libxrandr
    libxrender
    libxtst
    libxcb
    libxcb-keysyms
    zlib
  ];

  dontConfigure = true;

  # glibc's _FORTIFY_SOURCE wrappers (bits/fcntl2.h) give libc symbols like openat
  # internal linkage, which C++20 modules cannot re-export.
  hardeningDisable = [
    "fortify"
    "fortify3"
  ];

  # Nix's clang-wrapper injects -nostdlibinc, causing lito's -stdlib=libstdc++
  # to trip -Werror,-Wunused-command-line-argument in CEF's libcef_dll_wrapper.
  NIX_CFLAGS_COMPILE = "-Wno-unused-command-line-argument -U_FORTIFY_SOURCE -D_FORTIFY_SOURCE=0";

  # CEF's bundled Vulkan/SwiftShader and libcef.so live next to owe-web.
  autoPatchelfIgnoreMissingDeps = [ ];

  buildPhase = ''
    runHook preBuild
    export HOME="$TMPDIR/home"
    export XDG_CACHE_HOME="$TMPDIR/cache"
    export XDG_DATA_HOME="$TMPDIR/data"
    mkdir -p "$HOME" "$XDG_CACHE_HOME" "$XDG_DATA_HOME"
    git config --global --add safe.directory '*'

    pluginDir="$out/share/waywallen/plugins/org.waywallen.open-wallpaper-engine"
    mkdir -p "$pluginDir"

    OWE_WAYWALLEN_PLUGIN_BUNDLE_LAYOUT=ON lito install \
      -p owe-waywallen-plugin \
      --no-config \
      --frozen \
      --source-bundle "${sourceBundle}" \
      --profile release \
      --prefix "$pluginDir" \
      -j "$NIX_BUILD_CORES"
    runHook postBuild
  '';

  installPhase = ''
    runHook preInstall
    pluginDir="$out/share/waywallen/plugins/org.waywallen.open-wallpaper-engine"

    # Stamp a semver > 0.4.2 and < 0.4.3 so Waywallen prefers this Nix build
    # over any user-installed 0.4.2 copy, while still letting a future 0.4.3+ win.
    substituteInPlace "$pluginDir/plugin.toml" \
      --replace-fail 'version = "0.4.2"' 'version = "${version}"'

    mkdir -p "$out/bin"
    ln -s ../share/waywallen/plugins/org.waywallen.open-wallpaper-engine/bin/owe-scene "$out/bin/owe-scene"
    ln -s ../share/waywallen/plugins/org.waywallen.open-wallpaper-engine/bin/weweb/owe-web "$out/bin/owe-web"
    runHook postInstall
  '';

  preFixup = ''
    addAutoPatchelfSearchPath "$out/share/waywallen/plugins/org.waywallen.open-wallpaper-engine/bin/weweb"
    addAutoPatchelfSearchPath "${waywallenBridge}/lib"
  '';

  passthru = {
    inherit sourceBundle waywallenBridge;
  };

  meta = {
    description = "Open-source Wallpaper Engine scene and web renderer plugin for Waywallen";
    homepage = "https://github.com/waywallen/open-wallpaper-engine";
    license = lib.licenses.gpl3Plus;
    platforms = [ "x86_64-linux" ];
  };
}
