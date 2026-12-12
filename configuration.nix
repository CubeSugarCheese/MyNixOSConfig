# Edit this configuration file to define what should be installed on
# your system. Help is available in the configuration.nix(5) man page, on
# https://search.nixos.org/options and in the NixOS manual (`nixos-help`).

{
  config,
  pkgs,
  lib,
  ...
}:
let
  localPkgs = pkgs.callPackage ./packages { };
in
{
  # Use the systemd-boot EFI boot loader.
  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;
  boot.loader.timeout = 10;
  boot.loader.systemd-boot.configurationLimit = 10; # 防止 /boot 被旧内核塞满
  boot.consoleLogLevel = 2;

  boot.kernelPackages = pkgs.linuxPackages_latest;

  boot.extraModprobeConfig = ''
    options hid_apple fnmode=2
  '';

  networking.hostName = "nixos";
  networking.networkmanager.enable = true;
  networking.nftables.enable = true;
  networking.firewall = {
    trustedInterfaces = [ "Mihomo" ];
    extraReversePathFilterRules = ''iifname { "Mihomo" } accept comment "trusted interface"'';
  };

  # Set your time zone.
  time.timeZone = "Asia/Shanghai";

  # Select internationalisation properties.
  i18n.defaultLocale = "zh_CN.UTF-8";

  # Enable the X11 windowing system.
  services.xserver.enable = true;

  # Enable the Cinnamon Desktop Environment
  services.desktopManager.cinnamon.enable = true;
  services.xserver.displayManager.lightdm = {
    enable = true;
    background = localPkgs.windows10-wallpaper.filePath;
  };

  # Single source of truth for hardware power/lid actions (Cinnamon mirrors this in home.nix).
  services.logind.settings.Login = {
    HandleLidSwitch = "ignore";
    HandleLidSwitchExternalPower = "ignore";
    HandleLidSwitchDocked = "ignore";
    HandlePowerKey = "poweroff";
    HandleSuspendKey = "suspend";
    HandleHibernateKey = "hibernate";
  };

  # Configure keymap in X11
  services.xserver.xkb = {
    layout = "us";
    variant = "";
  };

  # Enable CUPS to print documents.
  services.printing.enable = true;

  # Enable sound with pipewire.
  services.pulseaudio.enable = false;
  security.rtkit.enable = true;
  services.pipewire = {
    enable = true;
    alsa.enable = true;
    alsa.support32Bit = true;
    pulse.enable = true;
    # If you want to use JACK applications, uncomment this
    # jack.enable = true;
  };

  users.users."cubic" = {
    isNormalUser = true;
    description = "cubic";
    extraGroups = [
      "networkmanager"
      "wheel"
      "docker"
    ];
  };

  programs.partition-manager.enable = true;

  programs.clash-verge = {
    enable = true;
    serviceMode = true;
    tunMode = true;
    autoStart = true;
  };

  programs.steam = {
    enable = true;
    package = pkgs.steam.override {
      steam-unwrapped = pkgs.steam-unwrapped.overrideAttrs (oldAttrs: {
        # PRIME Sync already uses NVIDIA for X11. Offload makes OpenGL copy frames through X11.
        postInstall = oldAttrs.postInstall + ''
          substituteInPlace "$out/share/applications/steam.desktop" \
            --replace-fail 'PrefersNonDefaultGPU=true' 'PrefersNonDefaultGPU=false' \
            --replace-fail 'X-KDE-RunOnDiscreteGpu=true' 'X-KDE-RunOnDiscreteGpu=false'
        '';
      });
    };
    fontPackages = with pkgs; [
      noto-fonts
      noto-fonts-color-emoji
      noto-fonts-cjk-sans
    ];
    extraCompatPackages = with pkgs; [
      # Temporary override until nixos-unstable updates proton-ge-bin to >= GE-Proton11-18
      # (fixes X11 minimize/restore main-thread deadlock in Unity 6 / D3D12 games like Limbus Company).
      (proton-ge-bin.overrideAttrs (
        finalAttrs: _prevAttrs: {
          version = "GE-Proton11-18";
          toolName = "${finalAttrs.version}-x86_64";
          src = fetchzip {
            url = "https://github.com/GloriousEggroll/proton-ge-custom/releases/download/${finalAttrs.version}/${finalAttrs.version}-x86_64.tar.gz";
            hash = "sha256-7j7oukmHaVddBGG3QxrXXf2mP935C8WPZjWXkD8qtG4=";
          };
        }
      ))
      dwproton-bin
    ];
  };

  programs.claude-desktop.enable = true;

  programs.direnv = {
    enable = true;
    nix-direnv.enable = true; # 提供更快的缓存机制
  };

  programs.gpaste.enable = true;
  programs.localsend = {
    enable = true;
    # Work around the Dart wrapper passing literal quotes in the zlib path.
    package = pkgs.symlinkJoin {
      inherit (pkgs.localsend) name meta;
      paths = [ pkgs.localsend ];
      nativeBuildInputs = [ pkgs.makeWrapper ];
      postBuild = ''
        rm "$out/bin/localsend_app"
        makeWrapper "${pkgs.localsend}/bin/localsend_app" "$out/bin/localsend_app" --prefix LD_LIBRARY_PATH : "${
          lib.makeLibraryPath [ pkgs.zlib ]
        }:${pkgs.localsend}/app/localsend/lib"
      '';
    };
  };

  environment.systemPackages = with pkgs; [
    git
    mission-center
    papirus-icon-theme
  ];

  system.stateVersion = "26.05"; # DO NOT MODIFY!

  nix.channel.enable = false;
  nix.package = pkgs.nixVersions.nix_2_35;
  nix.settings = {
    experimental-features = [
      "nix-command"
      "flakes"
    ];
    auto-optimise-store = true;
  };
  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 14d";
  };

  fonts.packages = with pkgs; [
    adwaita-fonts
    noto-fonts-color-emoji
    nerd-fonts.symbols-only
    nerd-fonts.jetbrains-mono
    noto-fonts-cjk-sans # 与思源黑体/宋体字形相同，无需重复安装 source-han-*
    noto-fonts-cjk-serif
    source-code-pro
    hack-font
    maple-mono.variable

    localPkgs.personal-fonts
    localPkgs.plangothic
  ];

  # 简单配置一下 fontconfig 字体顺序，以免 fallback 到不想要的字体
  # 比如日文港台异体字
  fonts.fontconfig = {
    defaultFonts = {
      emoji = [ "Noto Color Emoji" ];
      # 等宽
      monospace = [
        "JetBrainsMono Nerd Font" # 字体名称请与你安装的包对应
        "DejaVu Sans Mono"
      ];
      # 无衬线
      sansSerif = [
        "Noto Sans CJK SC"
      ];
      # 衬线
      serif = [
        "Noto Serif CJK SC"
      ];
    };
  };

  i18n.inputMethod = {
    enable = true;
    type = "fcitx5";
    fcitx5 = {
      addons = with pkgs; [
        fcitx5-fluent
        fcitx5-rime
        rime-data
        qt6Packages.fcitx5-chinese-addons
      ];
    };
  };

  hardware.graphics = {
    enable = true;
    enable32Bit = true;
    extraPackages = with pkgs; [
      intel-media-driver
    ];
  };

  hardware.nvidia = {
    modesetting.enable = true;
    # NVIDIA 595+ open modules: preserve VRAM across sleep via kernel notifiers.
    powerManagement = {
      enable = true;
      kernelSuspendNotifier = true;
    };
    # Keep the VRAM backing store on disk, even if /tmp is moved to tmpfs.
    moduleParams.nvidia.NVreg_TemporaryFilePath = "/var/tmp";
    open = true; # Use the open-source kernel module
    nvidiaSettings = true;
    package = config.boot.kernelPackages.nvidiaPackages.stable;

    prime = {
      sync.enable = true;
      intelBusId = "PCI:0:2:0";
      nvidiaBusId = "PCI:1:0:0";
    };
  };

  services.xserver.videoDrivers = [ "nvidia" ];

  services.xserver.screenSection = ''
    Option "NoFlip" "true"
  '';
  services.pcscd.enable = true;
  services.udev.packages = [ pkgs.yubikey-personalization ];
  services.udev.extraRules = ''
    KERNEL=="hidraw*", MODE="0666"
  '';

  services.fwupd.enable = true;
  zramSwap.enable = true;

  # 透明压缩 + 减少写入；compress 只对新写入的数据生效
  fileSystems."/".options = [
    "compress=zstd"
    "noatime"
  ];
  fileSystems."/home".options = [
    "compress=zstd"
    "noatime"
  ];
  fileSystems."/nix".options = [
    "compress=zstd"
    "noatime"
  ];
  services.btrfs.autoScrub = {
    enable = true;
    fileSystems = [ "/" ];
  };

  virtualisation.virtualbox.host.enable = true;
  virtualisation.virtualbox.host.enableExtensionPack = true;
  users.extraGroups.vboxusers.members = [ "cubic" ];

  virtualisation.docker.enable = true;

  # list all installed packages in /etc/current-system-packages
  environment.etc."current-system-packages".text =
    let
      packages = map (p: "${p.name}") config.environment.systemPackages;
      sortedUnique = builtins.sort builtins.lessThan (lib.unique packages);
      formatted = builtins.concatStringsSep "\n" sortedUnique;
    in
    formatted;
}
