# AGENT.md

Neovim 0.12+（nightly 含む）の組み込み機能を前提とした個人用 Neovim 設定。

## 構成

- `init.lua`: `config.options` → `config.keymaps` → `config.pack` → `plugins` の順で読み込む。
- `lua/config/options.lua`: 基本オプション、`<Leader>` (`Space`)、内蔵補完設定。プラグインより先に読み込む。
- `lua/config/keymaps.lua`: どのプラグインにも属さない汎用キーマップのみを置く。
- `lua/config/pack.lua`: `:PackUI` (vim.pack 管理プラグインの一覧・更新・削除 UI) を提供する。
- `lua/plugins/`: プラグイン・機能ごとの設定。`lua/plugins/init.lua` の `order` テーブルで読み込み順を明示管理する（`colorscheme` を先頭に維持）。
- `lsp/<name>.lua`: Neovim ネイティブ LSP 設定（rtp から自動読み込み）。有効化は `lua/plugins/lsp.lua` の `vim.lsp.enable()` で行う。
- `ftplugin/<ft>.lua`: ファイルタイプ固有設定。`vim.b.undo_ftplugin` も併せて更新する。
- `nvim-pack-lock.json`: `vim.pack` のロックファイル。手動編集しない。

## 方針・規約

- **プラグイン管理**: 組み込みの `vim.pack` を使う（`lazy.nvim` 等の外部マネージャは導入しない）。各 `lua/plugins/<name>.lua` 内で `vim.pack.add()`・`setup()`・プラグイン固有キーマップを完結させ、`lua/plugins/init.lua` の `order` に登録する。
- **LSP**: `require("lspconfig").<name>.setup()` のような旧 API は使わず、`lsp/<name>.lua` と `vim.lsp.enable()` を使う（`nvim-lspconfig` はデフォルト定義の提供元として利用）。
- **内蔵機能優先**: 補完は Neovim 内蔵機能（`autocomplete` / `completeopt`）を使うため補完プラグインは入れない。その他も標準機能・標準キー操作をむやみに上書きしない。
- **コメント**: 必要な補足のみ日本語で簡潔に書く。
- **キーマップの説明**: `desc` には英語で完結にどのプラグインで何をするかだけを説明する。
    - 例: `CodeDiff: Show` `fzf-lua: Live Grep` 

## 検証

設定変更後はヘッドレス起動でエラーが出ないことを確認する:

```sh
nvim --headless -c 'if !empty(v:errmsg) | cquit 1 | endif' +qa
```
