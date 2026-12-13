{ config, lib, pkgs, inputs, ... }:

{
  imports = [
    ./hardware-configuration.nix
    inputs.noctalia.nixosModules.default
    inputs.noctalia-greeter.nixosModules.default
  ];

  nix.settings = {
    experimental-features = [ "nix-command" "flakes" ];
    extra-substituters = [
      "https://noctalia.cachix.org"
      # neovim nightly のビルド済みバイナリ (neovim-nightly-overlay)
      "https://nix-community.cachix.org"
    ];
    extra-trusted-public-keys = [
      "noctalia.cachix.org-1:pCOR47nnMEo5thcxNDtzWpOxNFQsBRglJzxWPp3dkU4="
      "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
    ];
  };

  nixpkgs.config.allowUnfree = true;
  nixpkgs.config.permittedInsecurePackages = [
    "electron-40.10.5"
  ];

  boot.kernelModules = [ "i2c-dev" "i2c-piix4" "sg" ];
  boot.kernelParams = [ "amdgpu.hw_i2c=1" "amdgpu.dcdebugmask=0x800" ];

  boot.loader.systemd-boot.enable = true;
  boot.loader.efi.canTouchEfiVariables = true;
  boot.kernelPackages = pkgs.linuxPackages_latest;

  networking.hostName = "sanatia";
  networking.networkmanager.enable = true;

  # 有線インターフェース enp8s0 の IPv4 を固定する。NetworkManager の
  # プロファイルを宣言的に書き出すので、再インストール後も再現される。
  # autoconnect-priority を高くして既存の DHCP プロファイルより優先させる
  # (旧プロファイルは `nmcli con delete "有線接続 1"` で消してよい)。
  networking.networkmanager.ensureProfiles.profiles.enp8s0-static = {
    connection = {
      id = "enp8s0-static";
      uuid = "a57ece53-4de5-4234-85a4-c85b5f888da6";
      type = "ethernet";
      interface-name = "enp8s0";
      autoconnect = true;
      autoconnect-priority = 100;
    };
    ipv4 = {
      method = "manual";
      address1 = "192.168.10.123/24,192.168.10.1";
      dns = "192.168.10.1;1.1.1.1;";
      may-fail = false;
    };
    ipv6.method = "auto";
  };

  # Wake-on-LAN (有線 enp8s0)。systemd の .link で NIC に
  # WakeOnLan=magic を設定する。
  # S5 から復帰させるには BIOS で ErP を無効化し、PCIe デバイスからの
  # 電源オン ("PCIe Devices Power On" 等) を有効にしておく必要がある。
  networking.interfaces.enp8s0.wakeOnLan.enable = true;

  # mkchromecast はローカルに HTTP ストリームサーバを立て、Cast デバイスが
  # そこから音声を取りに来る。デフォルトの 5000 番への inbound を許可する。
  networking.firewall.allowedTCPPorts = [ 5000 ];

  time.timeZone = "Asia/Tokyo";

  i18n.defaultLocale = "ja_JP.UTF-8";

  i18n.inputMethod = {
    enable = true;
    type = "fcitx5";
    fcitx5 = {
      waylandFrontend = true;
      addons = with pkgs; [
        fcitx5-gtk
        fcitx5-skk
        inputs.ckk.packages.${pkgs.stdenv.hostPlatform.system}.fcitx5-ckk
      ];
    };
  };

  xdg.portal = {
    enable = true;
    extraPortals = with pkgs; [
      xdg-desktop-portal-gnome
      xdg-desktop-portal-gtk
    ];
    config = {
      niri = {
        default = [ "gnome" "gtk" ];
        # xdg-desktop-portal-gnome の FileChooser は org.gnome.Nautilus への
        # プロキシで、Nautilus 未導入だと "The name is not activatable" で
        # 失敗し、アプリ側にはエラーも出ずダイアログが開かない。
        # GTK 実装に回す。
        "org.freedesktop.impl.portal.FileChooser" = [ "gtk" ];
      };
    };
  };

  fonts.packages = with pkgs;[
    noto-fonts
    noto-fonts-cjk-sans
    noto-fonts-cjk-serif
    nerd-fonts.monaspace
    # JP (日本語字形) 版は nixpkgs の maple-mono (v7.9) に無く、v8 beta の
    # リリース zip にしか無いため src だけ差し替える。pname を変えないと
    # フォント名が NF のままになるので併せて変更。
    # 更新時: nix store prefetch-file --json <url> で hash を取り、
    # リリースタグと一緒に上げる (hashes.json は使われない)。
    (maple-mono.NF.overrideAttrs (old: {
      pname = "MapleMono-NF-JP";
      version = "8.0-beta.4";
      src = fetchurl {
        url = "https://github.com/subframe7536/maple-font/releases/download/v8.0-beta.4/MapleMono-NF-JP.zip";
        hash = "sha256-rwqaSc5mSy1bRZzx39FLP7JexA+agubH7KZvvCWsHq8=";
      };
    }))
    udev-gothic
  ];

  # 日本語は Noto Sans CJK JP で描画する。fontconfig の汎用ファミリ
  # (sans-serif / serif / monospace) に lang=ja のとき JP を先に持たせる。
  # 端末やブラウザなど fontconfig を使うアプリすべてに効く。
  fonts.fontconfig.localConf = ''
    <?xml version="1.0"?>
    <!DOCTYPE fontconfig SYSTEM "urn:fontconfig:fonts.dtd">
    <fontconfig>
      <match target="pattern">
        <test name="lang" compare="contains">
          <string>ja</string>
        </test>
        <test qual="any" name="family">
          <string>sans-serif</string>
        </test>
        <edit name="family" mode="prepend" binding="strong">
          <string>Noto Sans CJK JP</string>
        </edit>
      </match>

      <match target="pattern">
        <test name="lang" compare="contains">
          <string>ja</string>
        </test>
        <test qual="any" name="family">
          <string>serif</string>
        </test>
        <edit name="family" mode="prepend" binding="strong">
          <string>Noto Serif CJK JP</string>
        </edit>
      </match>

      <match target="pattern">
        <test name="lang" compare="contains">
          <string>ja</string>
        </test>
        <test qual="any" name="family">
          <string>monospace</string>
        </test>
        <edit name="family" mode="prepend" binding="strong">
          <string>Noto Sans Mono CJK JP</string>
        </edit>
      </match>
    </fontconfig>
  '';

  hardware.bluetooth = {
    enable = true;
  };

  services.hardware.openrgb = {
    enable = true;
    package = pkgs.openrgb-with-all-plugins;
    motherboard = "amd";
  };

  services.udev.extraRules = ''
  ACTION=="add|change", KERNEL=="event[0-9]*", ATTRS{name}=="*Controller Touchpad", ENV{LIBINPUT_IGNORE_DEVICE}="1"

  # Valve / HTC の VR デバイス (HMD, ベースステーション, トラッカー, ドングル)
  # を一般ユーザーから触れるようにする。SteamVR は自前の udev ルールを
  # /etc に入れようとするので、NixOS 側で同等のものを用意する。
  KERNEL=="hidraw*", ATTRS{idVendor}=="28de", MODE="0666", TAG+="uaccess"
  KERNEL=="hidraw*", ATTRS{idVendor}=="0bb4", MODE="0666", TAG+="uaccess"
  SUBSYSTEM=="usb", ATTR{idVendor}=="28de", MODE="0666", TAG+="uaccess"
  SUBSYSTEM=="usb", ATTR{idVendor}=="0bb4", MODE="0666", TAG+="uaccess"
  '';

  programs.niri = {
    enable = true;
    package = pkgs.niri-unstable;
  };

  programs.noctalia = {
    enable = true;
    recommendedServices.enable = true;
  };

  programs.noctalia-greeter = {
    enable = true;
    greeter-args = "--session niri";
  };

  hardware.graphics = {
    enable = true;
    enable32Bit = true;
  };

  # US 配列 (us) と Caps Lock → Ctrl (ctrl:nocaps)。
  # niri (Wayland) は xkb 設定を自前で持つので home/niri.nix 側にも
  # 同じ内容を書く。ここは Xwayland・greeter・TTY 向け。
  services.xserver.xkb = {
    layout = "us";
    options = "ctrl:nocaps,terminate:ctrl_alt_bksp";
  };

  # TTY の keymap を上の xkb 設定から生成する。ckbcomp 経由なので
  # レイアウトだけでなく ctrl:nocaps もコンソールに反映される。
  console.useXkbConfig = true;

  # xkb 設定を持たず XKB_DEFAULT_* を見る Wayland コンポジタ
  # (noctalia-greeter など) 用の既定値。niri は明示設定が優先される。
  environment.sessionVariables = {
    XKB_DEFAULT_LAYOUT = "us";
    XKB_DEFAULT_OPTIONS = "ctrl:nocaps";
  };

  services.pipewire = {
    enable = true;
    pulse.enable = true;
    extraConfig.pipewire-pulse."99-stop-microphone-auto-adjust" = {
      "pulse.rules" = [
        {
          matches = [
            { "application.process.binary" = "Discord"; }
          ];
          actions = {
            quirks = [ "block-source-volume" "block-sink-volume" ];
          };
        }
      ];
    };
  };

  users.users.yank = {
    isNormalUser = true;
    extraGroups = [ "wheel" "video" "render" "cdrom" "optical" ];
    shell = pkgs.bashInteractive;
  };

  programs.firefox.enable = true;

  programs.steam = {
    enable = true;
    extraCompatPackages = with pkgs; [
      proton-ge-bin
    ];
  };

  services.wivrn = {
    enable = true;
    openFirewall = true;

    # Monado の steamvr_lh ドライバを使う。SteamVR の lighthouse ドライバ
    # (openhouse で差し替え済み) を dlopen し、その追跡デバイスを WiVRn の
    # セッションに生やす。SteamVR が無い場合は lighthouse が見つからない
    # だけで、通常の WiVRn ストリーミングとして動く。
    monadoEnvironment = {
      WIVRN_USE_STEAMVR_LH = "1";

      # WiVRn からは master ビルドの openhouse ドライバを使う。
      # SteamVR 本体 (pressure-vessel) は glibc が古くロードできないので、
      # home-manager が作るシンボリックリンクファームを指す。
      STEAMVR_PATH = "${config.users.users.yank.home}/.local/share/openhouse/steamvr";
    };

    steam = {
      enable = true;
      importOXRRuntimes = true;
    };
  };

  programs.direnv.enable = true;

  environment.pathsToLink = [
    "/share/applications"
    "/share/xdg-desktop-portal"
  ];

  environment.systemPackages = with pkgs; [
    vim
    wget
    git
    gcc

    xwayland-satellite
  ];

  services.openssh.enable = true;

  services.tailscale = {
    enable = true;
  };

  system.stateVersion = "26.05";
}
