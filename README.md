# MyNixOSConfig

这套配置参考了 [Flakes aren't real and cannot hurt you](https://jade.fyi/blog/flakes-arent-real/)
的组织方式：flake 负责依赖锁定和标准入口，内部用普通 Nix 函数、模块、
`callPackage` 和包集合组合。

## 文件结构

- `flake.nix` / `flake.lock`：声明并锁定求值所需的外部 Nix 代码。
- `outputs.nix`：创建共享 `pkgs`，集中设置 `allowUnfree`、Rust 和静态 CJK 字体 overlay，
  通过 `nixpkgs.pkgs = pkgs` 交给 NixOS，提供系统、formatter 和本地包的 flake 输出。
- `nixos.nix`：通过函数参数和词法闭包连接外部 NixOS / Home Manager 模块，
  注入 Home Manager 所需的外部依赖。
- `configuration.nix`、`hardware-configuration.nix`、`nix-ld.nix`：
  普通模块，不接收整个 flake `inputs`。
- `home.nix`：接收 `llm-agents` 依赖并返回 Home Manager 模块，在 `home.packages`
  中直接引用和安装其中的 `dsh` 包。
- `packages/default.nix`：用 `callPackage` 定义普通属性集，集中提供本地包。


本地包通过单独的局部变量 `localPkgs = pkgs.callPackage ./packages { };` 引用
可以按以下方式分别引用包：

```nix
(with pkgs; [ git ripgrep ])
++ (with localPkgs; [ ab-download-manager wpsoffice ])
```

## 日常操作

```sh
nix fmt
nix flake check --no-build
nh os switch .
```

新增 Nix 文件后，先用 `git add <文件路径>` 将它们纳入 Git；本地 Git flake 只读取已跟踪文件。
`rebuild` 别名仍然会格式化并通过 `nh` 切换系统。

本地包也可以单独构建：

```sh
nix build .#ab-download-manager
nix build .#clice
nix build .#personal-fonts
nix build .#plangothic
nix build .#wpsoffice
```

## rclone 接入 Google Drive

通过 `nh os switch .` 安装 rclone。在 [Google Cloud Console](https://console.cloud.google.com/)
为项目启用 **Google Drive API**，配置 OAuth 同意屏幕，并创建类型为 **桌面应用** 的 OAuth 客户端。
如果外部应用处于测试状态，先把要授权的 Google 账号加入测试用户。测试状态下的授权通常在 7 天后过期。
详见 [rclone 的 OAuth 客户端设置说明](https://rclone.org/drive/#making-your-own-client-id)。

以普通用户运行 `rclone config`，按提示创建连接：

1. 选 `n` 新建，名称填 `google-driver`，存储类型填 `drive`。
2. 输入 OAuth 客户端 ID 和密钥。需要上传时选择 `drive`，只需浏览和下载时选择 `drive.readonly`。
3. 服务账号文件留空，跳过高级配置，选择用本机浏览器登录并授权。个人云端硬盘在 Shared Drive 提示处选 `n`，最后保存。

授权后检查能否列出网盘根目录：

```sh
rclone lsf google-driver:
```

OAuth 凭据保存在本机的 rclone 配置文件中。用 `rclone config file` 查看路径，避免把该文件提交到 Git。

Home Manager 会在登录后通过 `rclone-google-drive.service` 将 `google-driver:` 挂载到 `~/GoogleDrive`。
可以用 `systemctl --user status rclone-google-drive.service` 查看状态，用
`systemctl --user stop rclone-google-drive.service` 卸载。

## 不通过 flake 复用本地包

包集合不依赖 flakes；可以直接用调用方提供的 nixpkgs 实例化：

```nix
let
  pkgs = import <nixpkgs> {
    config.allowUnfree = true;
  };
  localPkgs = pkgs.callPackage ./packages { };
in
localPkgs.ab-download-manager
```
```sh
nix-build --expr "let pkgs = import <nixpkgs> {config.allowUnfree = true;}; localPkgs = pkgs.callPackage ./packages {}; in localPkgs.clice"
# or
nix build --impure --expr "let pkgs = import <nixpkgs> {config.allowUnfree = true;}; localPkgs = pkgs.callPackage ./packages {}; in localPkgs.clice"
```

也可以直接调用单个包定义，例如 `pkgs.callPackage ./packages/clice.nix { }`。

