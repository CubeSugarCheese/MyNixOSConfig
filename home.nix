inputs:
{
  config,
  lib,
  osConfig,
  pkgs,
  ...
}:

let
  localPkgs = pkgs.callPackage ./packages { };

  logindLogin = osConfig.services.logind.settings.Login;

  mapLogindPowerAction =
    {
      ignoreAction,
      action,
    }:
    {
      ignore = ignoreAction;
      suspend = "suspend";
      hybrid-sleep = "suspend";
      suspend-then-hibernate = "suspend";
      hibernate = "hibernate";
      poweroff = "shutdown";
      halt = "shutdown";
    }
    .${action} or (throw "Unsupported systemd-logind action for Cinnamon power mapping: ${action}");

  lidBatteryAction = logindLogin.HandleLidSwitch or "suspend";
  lidAcAction = logindLogin.HandleLidSwitchExternalPower or lidBatteryAction;
  lidDockedAction = logindLogin.HandleLidSwitchDocked or "ignore";

  rustToolchain = pkgs.rust-bin.stable.latest.default.override {
    extensions = [
      "rust-src"
      "rust-analyzer"
      "clippy"
      "rustfmt"
    ];
  };
in
{
  home.username = "cubic";
  home.homeDirectory = "/home/cubic";

  fonts.fontconfig.enable = true;
  # The store file is read-only; restore its link if a font manager replaces it.
  xdg.configFile."fontconfig/conf.d/10-hm-fonts.conf".force = true;

  xdg.dataFile."fcitx5/rime/default.custom.yaml".text = ''
    patch:
      "menu/page_size": 9
  '';

  # Default to simplified Chinese when entering either pinyin schema.
  xdg.dataFile."fcitx5/rime/luna_pinyin.custom.yaml".force = true;
  xdg.dataFile."fcitx5/rime/luna_pinyin.custom.yaml".text = ''
    patch:
      "switches/@2/reset": 1
      "schema/dependencies/+": [ch3, en2]
      "engine/segmentors/@before 2": affix_segmentor@download_en2_prefixed
      "engine/translators/+":
        - script_translator@download_ch3
        - table_translator@download_en2
        - table_translator@download_en2_prefixed
      download_ch3:
        dictionary: ch3
        prism: ch3
        user_dict: ch3
        enable_sentence: false
        enable_completion: true
        initial_quality: 1
      download_en2:
        dictionary: en2
        prism: en2
        user_dict: en2
        enable_sentence: false
        enable_completion: true
        initial_quality: 0.5
      "recognizer/patterns/download_en2_prefixed": "^;[A-Za-z0-9@.'-]*$"
      download_en2_prefixed:
        dictionary: en2
        prism: en2
        user_dict: en2
        tag: download_en2_prefixed
        prefix: ";"
        delimiter: " "
        tips: "〔英文词库〕"
        enable_sentence: false
        enable_completion: true
  '';
  xdg.dataFile."fcitx5/rime/terra_pinyin.custom.yaml".force = true;
  xdg.dataFile."fcitx5/rime/terra_pinyin.custom.yaml".text = ''
    patch:
      "switches/@2/reset": 1
      "schema/dependencies/+": [ch3, en2]
      "engine/segmentors/@before 2": affix_segmentor@download_en2_prefixed
      "engine/translators/+":
        - script_translator@download_ch3
        - table_translator@download_en2
        - table_translator@download_en2_prefixed
      download_ch3:
        dictionary: ch3
        prism: ch3
        user_dict: ch3
        enable_sentence: false
        enable_completion: true
        initial_quality: 1
      download_en2:
        dictionary: en2
        prism: en2
        user_dict: en2
        enable_sentence: false
        enable_completion: true
        initial_quality: 0.5
      "recognizer/patterns/download_en2_prefixed": "^;[A-Za-z0-9@.'-]*$"
      download_en2_prefixed:
        dictionary: en2
        prism: en2
        user_dict: en2
        tag: download_en2_prefixed
        prefix: ";"
        delimiter: " "
        tips: "〔英文词库〕"
        enable_sentence: false
        enable_completion: true
  '';

  # Imported dictionaries remain writable in the Rime user data directory.
  xdg.dataFile."fcitx5/rime/ch3.schema.yaml".force = true;
  xdg.dataFile."fcitx5/rime/ch3.schema.yaml".text = ''
    schema:
      schema_id: ch3
      name: 中文导入词库
      version: "1"
    translator:
      dictionary: ch3
      prism: ch3
    speller:
      alphabet: abcdefghijklmnopqrstuvwxyz
      delimiter: " '"
      algebra:
        - abbrev/^([a-z]).+$/$1/
        - abbrev/^([zcs]h).+$/$1/
        - derive/^([nl])ve$/$1ue/
        - derive/^([jqxy])u/$1v/
  '';
  xdg.dataFile."fcitx5/rime/en2.schema.yaml".force = true;
  xdg.dataFile."fcitx5/rime/en2.schema.yaml".text = ''
    schema:
      schema_id: en2
      name: 英文导入词库
      version: "1"
    translator:
      dictionary: en2
      prism: en2
    speller:
      alphabet: abcdefghijklmnopqrstuvwxyz
      algebra: []
  '';

  # Keep a separate name from the mutable autostart item written by the app.
  # The app's own "start on boot" setting should remain disabled.
  xdg.configFile."autostart/ab-download-manager.desktop" = {
    force = true;
    text = ''
      [Desktop Entry]
      Type=Application
      Name=AB Download Manager
      Exec=${localPkgs.ab-download-manager}/bin/ab-download-manager --background
      Icon=ab-download-manager
      Terminal=false
      NoDisplay=true
    '';
  };

  xdg.configFile."autostart/org.waywallen.waywallen.desktop".text = ''
    [Desktop Entry]
    Type=Application
    Name=Waywallen
    Exec=${lib.getExe localPkgs.waywallen} --no-ui
    Icon=org.waywallen.waywallen
    Terminal=false
  '';

  # Move the writable autostart entry left by older generations out of XDG autostart.
  home.activation.disableVarietyAutostart =
    let
      oldAutostart = "${config.xdg.configHome}/autostart/variety.desktop";
      backupDir = "${config.xdg.configHome}/variety";
    in
    lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      if [ -e ${lib.escapeShellArg oldAutostart} ] || [ -L ${lib.escapeShellArg oldAutostart} ]; then
        run ${pkgs.coreutils}/bin/mkdir -p -- ${lib.escapeShellArg backupDir}
        run ${pkgs.coreutils}/bin/mv --backup=numbered -- ${lib.escapeShellArg oldAutostart} ${lib.escapeShellArg "${backupDir}/variety.desktop.disabled"}
      fi
    '';

  # Cinnamon rewrites applet settings, so update the writable JSON in place.
  # https://forums.linuxmint.com/viewtopic.php?t=424754
  home.activation.configureCinnamonMenuKey = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    run ${pkgs.python3}/bin/python3 - "${config.xdg.configHome}/cinnamon/spices/menu@cinnamon.org" <<'PY'
    import json
    from pathlib import Path
    import shutil
    import sys

    for path in Path(sys.argv[1]).glob("*.json"):
        settings = json.loads(path.read_text())
        binding = settings.get("overlay-key")
        if binding is None or binding.get("value") == "Hyper_L::":
            continue
        backup = path.with_suffix(".json.before-xcape")
        if not backup.exists():
            shutil.copy2(path, backup)
        binding["value"] = "Hyper_L::"
        path.write_text(json.dumps(settings, ensure_ascii=False, indent=4) + "\n")
    PY
  '';

  # Leave Super+Space to the input method while retaining the layout keys.
  dconf.settings."org/cinnamon/desktop/keybindings/wm" = {
    switch-input-source = [ "XF86Keyboard" ];
    switch-input-source-backward = [ "<Shift>XF86Keyboard" ];
  };

  dconf.settings."org/cinnamon/desktop/background" = {
    picture-uri = "file://${localPkgs.windows10-wallpaper.filePath}";
    picture-options = "zoom";
  };

  dconf.settings."org/cinnamon/desktop/background/slideshow" = {
    slideshow-enabled = false;
  };

  # Mirror NixOS systemd-logind hardware power/lid actions so logout/reboot never races logind.
  dconf.settings."org/cinnamon/settings-daemon/plugins/power" = {
    lid-close-battery-action = mapLogindPowerAction {
      ignoreAction = "blank";
      action = lidBatteryAction;
    };
    lid-close-ac-action = mapLogindPowerAction {
      ignoreAction = "blank";
      action = lidAcAction;
    };
    lid-close-suspend-with-external-monitor = lidDockedAction != "ignore";
    button-power = mapLogindPowerAction {
      ignoreAction = "nothing";
      action = logindLogin.HandlePowerKey or "poweroff";
    };
    button-suspend = mapLogindPowerAction {
      ignoreAction = "nothing";
      action = logindLogin.HandleSuspendKey or "suspend";
    };
    button-hibernate = mapLogindPowerAction {
      ignoreAction = "nothing";
      action = logindLogin.HandleHibernateKey or "hibernate";
    };
  };

  services.xcape = {
    enable = true;
    mapExpression = {
      Super_L = "Hyper_L";
      Super_R = "Hyper_L";
    };
  };

  # 设置鼠标指针大小以及字体 DPI（适用于 4K 显示器）
  xresources.properties = {
    "Xcursor.size" = 16;
    "Xft.dpi" = 172;
  };

  xdg.userDirs = {
    enable = true;
    createDirectories = true; # 自动创建英文目录
    desktop = "${config.home.homeDirectory}/Desktop";
    documents = "${config.home.homeDirectory}/Documents";
    download = "${config.home.homeDirectory}/Downloads";
    music = "${config.home.homeDirectory}/Music";
    pictures = "${config.home.homeDirectory}/Pictures";
    publicShare = "${config.home.homeDirectory}/Public";
    templates = "${config.home.homeDirectory}/Templates";
    videos = "${config.home.homeDirectory}/Videos";
  };

  home.packages = with pkgs; [
    # cli software
    fastfetch
    ripgrep
    rclone
    xcape
    nix-weather
    p7zip
    yubikey-manager
    gnupg
    claude-code
    codex
    android-tools
    act
    openssl
    jq
    # gui software
    google-chrome
    wechat
    qq
    keyguard
    hmcl
    feishu
    github-desktop
    yubioath-flutter
    splayer-next
    peazip
    inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system}.dsh
    inputs.antigravity-nix.packages.${pkgs.stdenv.hostPlatform.system}.google-antigravity-no-fhs
    inputs.antigravity-nix.packages.${pkgs.stdenv.hostPlatform.system}.google-antigravity-cli
    localPkgs.ab-download-manager
    localPkgs.waywallen
    localPkgs.wpsoffice
    # language enviroment
    ## nix
    nixd
    nixfmt
    ## java
    jdk25
    ## python
    python314
    pyrefly
    ## typst
    typst
    ## javascript
    nodejs_latest
    ## go
    go
    gopls
    delve
    ## rust
    rustToolchain
  ];

  programs.vscodium = {
    enable = true;
    mutableExtensionsDir = false;
    profiles.default.extensions = with pkgs.vscode-extensions; [
      ms-ceintl.vscode-language-pack-zh-hans

      # language support
      redhat.vscode-xml
      jnoortheen.nix-ide
      localPkgs.clice
      tamasfe.even-better-toml
      dbaeumer.vscode-eslint
      bradlc.vscode-tailwindcss
      esbenp.prettier-vscode
      ms-python.python
      localPkgs.vscode-pyrefly
      ms-python.debugpy
      charliermarsh.ruff
      rust-lang.rust-analyzer
      myriad-dreamin.tinymist
      golang.go

      # misc
      editorconfig.editorconfig
    ];
  };

  programs.git = {
    enable = true;
    signing = {
      key = "E5B4A6DF824508E68D05F163453509314E993365";
      signByDefault = true;
      format = "openpgp";
    };
    settings = {
      user = {
        name = "catalycat";
        email = "me@catalycat.rs";
      };
    };
  };

  programs.ssh = {
    enable = true;
    enableDefaultConfig = false;

    settings."*" = {
      AddKeysToAgent = "yes";
      IdentityFile = "~/.ssh/catalycat";
      IPQoS = "none";
    };

    settings."github.com" = {
      hostname = "ssh.github.com";
      user = "git";
      port = 443;
      identityFile = "~/.ssh/catalycat";
      identitiesOnly = true;
    };
  };

  services.gpg-agent = {
    enable = true;
    enableSshSupport = true;
    pinentry.package = pkgs.pinentry-qt;
  };

  # Manage GnuPG keyboxd via systemd socket activation (matching gpg-agent)
  # so it shuts down cleanly on logout/shutdown and clears stale dotlocks
  # after an unclean power-off before opening pubring.db.
  systemd.user.sockets.keyboxd = {
    Unit = {
      Description = "GnuPG public key management daemon";
    };

    Socket = {
      ListenStream = "%t/gnupg/S.keyboxd";
      FileDescriptorName = "std";
      Service = "keyboxd.service";
      SocketMode = "0600";
      DirectoryMode = "0700";
    };

    Install.WantedBy = [ "sockets.target" ];
  };

  systemd.user.services.keyboxd = {
    Unit = {
      Description = "GnuPG public key management daemon";
      Requires = [ "keyboxd.socket" ];
      After = [ "keyboxd.socket" ];
      RefuseManualStart = true;
    };

    Service = {
      Environment = "GNUPGHOME=${config.home.homeDirectory}/.gnupg";
      ExecStartPre = toString (
        pkgs.writeShellScript "keyboxd-clean-stale-locks" ''
          set -eu
          uid="$(${pkgs.coreutils}/bin/id -u)"
          keyboxDir="${config.home.homeDirectory}/.gnupg/public-keys.d"
          if [ -d "$keyboxDir" ] && ! ${pkgs.procps}/bin/pgrep -u "$uid" -x keyboxd >/dev/null 2>&1; then
            ${pkgs.findutils}/bin/find "$keyboxDir" -maxdepth 1 -type f \( -name 'pubring.db.lock' -o -name '.#lk*' \) -delete
          fi
        ''
      );
      ExecStart = "${pkgs.gnupg}/libexec/keyboxd --supervised";
      ExecReload = "${pkgs.gnupg}/bin/gpgconf --reload keyboxd";
      IgnoreSIGPIPE = true;
    };
  };

  systemd.user.services.rclone-google-drive = {
    Unit = {
      Description = "Mount Google Drive with rclone";
      After = [ "network-online.target" ];
    };

    Service = {
      Type = "notify";
      Environment = "PATH=/run/wrappers/bin:/run/current-system/sw/bin";
      ExecStartPre = "${pkgs.coreutils}/bin/mkdir -p %h/GoogleDrive";
      ExecStart = ''${pkgs.rclone}/bin/rclone mount google-driver: %h/GoogleDrive --config="${config.xdg.configHome}/rclone/rclone.conf" --vfs-cache-mode writes'';
      ExecStop = "/run/wrappers/bin/fusermount3 -u %h/GoogleDrive";
      TimeoutStartSec = "30s";
      Restart = "on-failure";
      RestartSec = "15s";
    };

    Install.WantedBy = [ "default.target" ];
  };

  home.sessionVariables = {
    EDITOR = "codium --wait";
    RUST_SRC_PATH = "${rustToolchain}/lib/rustlib/src/rust/library";
  };

  # 自带 ls/ll/la/lt 等别名
  programs.eza = {
    enable = true;
    git = true;
    icons = "auto";
  };

  programs.starship = {
    enable = true;
    # 自定义配置
    settings = {
      add_newline = false;
      aws.disabled = true;
      gcloud.disabled = true;
      line_break.disabled = true;
    };
  };

  programs.mpv = {
    enable = true;
    package = pkgs.mpv.override {
      scripts = with pkgs.mpvScripts; [
        uosc
        sponsorblock
      ];
    };
    # mpv 自身配置
    config = {
      profile = "high-quality";
      ytdl-format = "bestvideo+bestaudio";
    };
  };

  programs.codexDesktopLinux = {
    enable = true;
    linuxFeatures = [
      "read-aloud"
      "ui-tweaks"
    ];
  };

  programs.bash = {
    enable = true;
    enableCompletion = true;

    shellAliases = {
      rebuild = ''(cd "${config.programs.nh.flake}" && nix fmt && nh os switch .)'';
    };

    bashrcExtra = ''
      bind 'set enable-bracketed-paste off'
    '';
  };

  programs.nh = {
    enable = true;
    flake = "/home/cubic/workbench/MyNixOSConfig";

    clean = {
      enable = true;
      extraArgs = "--keep-since 4d --keep 3";
    };
  };

  home.stateVersion = "26.05"; # DO NOT MODIFY!
}
