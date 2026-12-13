{ config, lib, pkgs, inputs, ... }:

let
  # SteamVR の lighthouse ドライバ (SteamVR 純正の置き換え)。
  # WiVRn からは Monado の steamvr_lh ドライバ経由で使う。
  openhouse = pkgs.callPackage ./packages/openhouse { };
in
{
  imports = [
    # NOTE: home-manager now ships its own programs.noctalia module
    # (modules/programs/noctalia). Importing noctalia's home module too
    # used to double-declare options like programs.noctalia.checkConfig.
    ./home/noctalia.nix
    ./home/niri.nix
    ./home/theme.nix
    ./home/zellij.nix
    ./home/navidrome.nix
  ];

  home.stateVersion = "26.05";

  home.sessionPath = [
    "$HOME/.bun/bin"
    "$HOME/.cargo/bin"
    "$HOME/.local/bin"
  ];

  home.sessionVariables = {
    SEARXNG_URL = "http://searxng.tail9bbb5.ts.net:8080/";
    EDITOR = "nvim";
    AGY_CLI_HIDE_ACCOUNT_INFO = 1;

    # WiVRn の steamvr_lh に master ビルドの openhouse ドライバを見せる
    # (SteamVR 本体は pressure-vessel の都合で v1.0.3 のまま)。
    STEAMVR_PATH = "${config.home.homeDirectory}/.local/share/openhouse/steamvr";
  };

  # WiVRn が読む SteamVR ビュー ($HOME/.local/share/openhouse/steamvr) を
  # 作り直す。SteamVR 本体には触らない。既に同じドライバなら何もしない。
  home.activation.openhouse = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    if [[ -d "$HOME/.local/share/Steam/steamapps/common/SteamVR/drivers/lighthouse" \
       || -d "$HOME/.steam/steam/steamapps/common/SteamVR/drivers/lighthouse" ]]; then
      ${openhouse}/bin/openhouse-steamvr-farm || true
    fi
  '';

  programs.fzf = {
    enable = true;

    defaultOptions = [
      "--height 40%"
      "--layout=reverse"
      "--border"
      "--inline-info"
    ];
  };

  programs.direnv.enable = true;

  programs.emacs = {
    enable = true;
  };

  # 設定は Nix では管理しない (~/.config/nvim を直接編集する)。
  # sideloadInitLua を有効にすると home-manager は ~/.config/nvim/init.lua を
  # 書き換えず、プロバイダ設定だけをラッパーの --cmd で渡す。
  programs.neovim = {
    enable = true;
    sideloadInitLua = true;
    package = inputs.neovim-nightly-overlay.packages.${pkgs.stdenv.hostPlatform.system}.default;
    extraPackages = with pkgs; [
      tree-sitter
      fzf
      rust-analyzer
      nixd
      lua-language-server
    ];
  };

  programs.ghostty = {
    enable = true;
    enableFishIntegration = true;
    settings = {
      command = "${pkgs.fish}/bin/fish";
      window-decoration = false;
      font-family = "Maple Mono NF JP";
      font-size = 12;
    };
  };

  programs.git = {
    enable = true;
    settings = {
      user = {
        name = "yanknvim";
        email = "yanknvim@gmail.com";
      };
      init.defaultBranch = "main";
      ghq.root = "~/src";
      ghq.user = "yanknvim";
    };
  };

  programs.bash = {
    enable = true;
  };

  programs.fish = {
    enable = true;

    shellAbbrs = {
      oc = "opencode";
      v = "nvim";

      nrs = "sudo nixos-rebuild switch --flake .";
    };

    # Ctrl-g で ghq のリポジトリを fzf から選んで cd する (fish-ghq)。
    interactiveShellInit = ''
      set fish_greeting
      set -g GHQ_SELECTOR fzf
    '';

    plugins = [
      {
        name = "pure";
        src = pkgs.fishPlugins.pure.src;
      }
      {
        name = "grc";
        src = pkgs.fishPlugins.grc.src;
      }
      {
        name = "ghq";
        src = inputs.fish-ghq;
      }
    ];
  };

  programs.zoxide = {
    enable = true;
    enableZshIntegration = true;
  };

  programs.herdr = {
    enable = true;
    settings = {
      onboarding = false;

      terminal.default_shell = "${pkgs.fish}/bin/fish";

      keys = {
        prefix = "ctrl+a";
      };
    };
  };

  # Herdr 2 の core (hc) は ~/.config/herdr-core/config.toml を読む。
  # 新しい端末のシェルは core の環境変数 $SHELL (= ログインシェル) で決まり、
  # このファイルの shell キーでは変わらない。fish は configuration.nix の
  # users.users.yank.shell で設定している。shell キーは従来どおり fish を指す。
  xdg.configFile."herdr-core/config.toml".text = ''
    shell = [ "${pkgs.fish}/bin/fish" ]
  '';

  programs.pi-coding-agent = {
    enable = true;
    # nixpkgs の pi-coding-agent は更新が遅いため、llm-agents のビルドを使う
    # (home-manager モジュールの既定は pkgs.pi-coding-agent)。
    package = pkgs.llm-agents.pi;
    extraPackages = [
      pkgs.nodejs
    ];
  };

  programs.obs-studio = {
    enable = true;
    plugins = with pkgs.obs-studio-plugins; [
      wlrobs
      obs-backgroundremoval
      obs-pipewire-audio-capture
      obs-vaapi
      obs-vkcapture
    ];
  };

  programs.lazygit.enable = true;
  programs.helix = {
    settings.theme = "kanagawa";
    enable = true;
  };

  home.packages = with pkgs; [
    mkchromecast

    spotify
    nemo
    yazi

    tree
    gh
    ghq

    deno

    sqlite
    python3
    # `dsh plugin --profile <name> add ...` が profile 内で pnpm に転送するため
    pnpm
    fastfetch
    btop-rocm

    skkDictionaries.l
    inputs.ckk.packages.${pkgs.stdenv.hostPlatform.system}.ckk

    llm-agents.dsh
    llm-agents.bb-app

    llm-agents.opencode2
    llm-agents.antigravity-cli
    # 公式の静的バイナリ。llm-agents版はソースビルドで orx-host を埋め込んでおらず
    # `orx exp run --backend local` が失敗するため差し替え (packages/openresearch-cli.nix 参照)。
    (pkgs.callPackage ./packages/openresearch-cli.nix { })

    # niri のスクラッチパッド管理。退避先は niri 側で宣言した
    # `stash` ワークスペース (home/niri.nix の workspaces)。
    inputs.niri-scratchpad.packages.${pkgs.stdenv.hostPlatform.system}.default

    ffmpeg

    # Herdr 2: デスクトップアプリ (herdr-app) と、端末を保持するコア (hc)。
    # herdr-desktop は herdr-core の store path を探索先に埋め込むので、
    # 両方入れておけば PATH の通っていないランチャーからでも core を見つける。
    herdr-core
    herdr-desktop

    uv
    # wl-paste / wl-copy。niri は wlr-data-control を実装しているので
    # フォーカスが無い状態でもクリップボードを読める。
    wl-clipboard
    gimp
    rocmPackages.amdsmi

    vesktop
    wayvr
    xrizer
    mangohud

    # openhouse のツール (openhouse-viewer, lhtool, lhcapture など) と、
    # SteamVR にドライバを差し込む openhouse-install。
    # ドライバ自体の差し替えは下の home.activation で行う。
    openhouse

    krita
    imv

    vlc

    asunder

    abcde
    flac
    lame

    vscode
  
    audacious

    jujutsu

    grc

    adwaita-icon-theme

    llama-cpp-rocm

    pavucontrol
    inputs.hermes-agent.packages.${pkgs.system}.desktop
    inputs.hermes-agent.packages.${pkgs.system}.default

    t3code

    blender
  ];
}
