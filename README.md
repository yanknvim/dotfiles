# dotfiles

GNU Stow でホームディレクトリに配置する dotfiles。NixOS から Arch Linux へ移行するにあたり、
NixOS/home-manager の構成は捨てて、実際に使い続ける設定だけを平文で持つ。

## レイアウト

リポジトリ直下のディレクトリが 1 パッケージ。各パッケージは `$HOME` と同じ構造を持つ。

```text
dotfiles/
├── nvim/
│   └── .config/
│       └── nvim/        -> ~/.config/nvim
├── emacs/
│   └── .emacs.d/        -> ~/.emacs.d
├── git/
│   └── .config/
│       └── git/         -> ~/.config/git
└── helix/
    └── .config/
        └── helix/       -> ~/.config/helix
```

## 使い方

リポジトリ直下で実行する。

```sh
# 何がリンクされるか確認（dry-run）
stow --target="$HOME" --verbose --simulate nvim emacs git helix

# リンクする
stow --target="$HOME" --verbose nvim emacs git helix

# リンクを貼り直す
stow --target="$HOME" --verbose --restow nvim emacs git helix

# リンクを削除する（実体はリポジトリ側に残る）
stow --target="$HOME" --verbose --delete nvim emacs git helix
```

`$HOME` 側に実体ファイルがあると衝突する。初回は退避してから stow する。

```sh
mv ~/.config/nvim ~/.config/nvim.bak
mv ~/.emacs.d ~/.emacs.d.bak
stow --target="$HOME" --verbose nvim emacs git helix
```

## パッケージ

| パッケージ | 配置先 | 中身 |
| --- | --- | --- |
| `nvim` | `~/.config/nvim` | `vim.pack` 構成の Lua 設定。プラグイン実体は `~/.local/share/nvim` |
| `emacs` | `~/.emacs.d` | `init.el`（`use-package`）+ `early-init.el` |
| `git` | `~/.config/git` | `user`、`init.defaultBranch`、`ghq` |
| `helix` | `~/.config/helix` | テーマのみ |

## Arch で入れるもの

dotfiles が要求するものだけ。`paru -S --needed ...` などで入れる。

| パッケージ | 用途 |
| --- | --- |
| `neovim` | `vim.pack` を使うので 0.12 以上 |
| `ripgrep`, `fd` | `fzf-lua` の live_grep / files |
| `lazygit` | `<Leader>lg` の toggleterm |
| `base-devel`, `tree-sitter-cli` | nvim-treesitter のパーサビルド |
| `lua-language-server`, `rust-analyzer` | `vim.lsp.enable` で有効化している LSP |
| `emacs` | 素の `emacs`（GUI は `emacs-wayland` など好みで） |
| `git`, `ghq` | 設定とリポジトリ管理 |
| `helix` | 設定はテーマのみ |
| `stow` | このリポジトリの配置 |
| `ttf-udev-gothic`, Monaspace Nerd Font | `init.el` が指定するフォント（無いと豆腐になる） |

## 移行していないもの

Arch 側で別途用意する（このリポジトリには入れていない）。

- fish（`config.fish` / プラグイン / 履歴）
- ターミナル（ghostty）、niri、zellij
- 日本語入力（fcitx5 + ckk）、kanata
- AI エージェント（pi / opencode / herdr など）の設定と認証情報

## 注意

- `.gitignore` はリポジトリ管理用。stow がリンクしないようにしたいファイルは各パッケージの `.stow-local-ignore` に書く。
- Neovim のプラグイン実体（`vim.pack`）と Emacs の `elpa/` はリポジトリに含めない。`nvim-pack-lock.json` のみ管理する。
- `~/.config/gh`（`gh` の認証情報）は持ち込まない。`gh auth login` で入れ直す。

## LLM
Qwen4-35B-A3B-GSQ-RCO-IQ3-XXS
Inkling-2-Mini
