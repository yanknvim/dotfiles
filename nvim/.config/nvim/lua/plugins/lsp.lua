vim.pack.add({
    "https://github.com/neovim/nvim-lspconfig",
    "https://github.com/rachartier/tiny-inline-diagnostic.nvim",
})

require("tiny-inline-diagnostic").setup({})

vim.diagnostic.config({ virtual_text = false })

-- lua_ls の設定は lsp/lua_ls.lua
vim.lsp.enable({ "rust_analyzer", "nixd", "lua_ls" })
