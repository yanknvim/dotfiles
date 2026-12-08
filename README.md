# dotfiles

GNU Stow でホームディレクトリに配置する dotfiles。

## レイアウト

リポジトリ直下のディレクトリが 1 パッケージ。各パッケージは `$HOME` と同じ構造を持つ。

```text
dotfiles/
└── nvim/
    └── .config/
        └── nvim/        -> ~/.config/nvim
```

## 使い方

リポジトリ直下で実行する。

```sh
# 何がリンクされるか確認（dry-run）
stow --target="$HOME" --verbose --simulate nvim

# リンクする
stow --target="$HOME" --verbose nvim

# リンクを貼り直す
stow --target="$HOME" --verbose --restow nvim

# リンクを削除する（実体はリポジトリ側に残る）
stow --target="$HOME" --verbose --delete nvim
```

`$HOME` 側に実体ファイルがあると衝突する。初回は退避してから stow する。

```sh
mv ~/.config/nvim ~/.config/nvim.bak
stow --target="$HOME" --verbose nvim
```

## パッケージ

| パッケージ | 配置先 |
| --- | --- |
| `nvim` | `~/.config/nvim` |

## 注意

- `.gitignore` はリポジトリ管理用。stow がリンクしないようにしたいファイルは各パッケージの `.stow-local-ignore` に書く。
- Neovim のプラグイン実体（`vim.pack`）は `~/.local/share/nvim` に入るため、このリポジトリには含まれない。`nvim-pack-lock.json` のみ管理する。
