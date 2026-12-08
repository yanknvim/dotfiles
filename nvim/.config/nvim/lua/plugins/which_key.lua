vim.pack.add({
    "https://github.com/folke/which-key.nvim"
})

require("which-key").setup{}

vim.keymap.set("n", "<Leader>?", function()
    require("which-key").show({ global = false })
end, { desc = "which-key: Show Buffer Keymaps" })
