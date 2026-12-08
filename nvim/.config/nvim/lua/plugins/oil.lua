vim.pack.add({ "https://github.com/stevearc/oil.nvim" })

require("oil").setup()

vim.keymap.set("n", "<Leader><Leader>", function()
    require("oil").open()
end, { desc = "oil.nvim: Open Buffer Directory" })

vim.keymap.set("n", "<Leader>o", function()
    require("oil").open(".")
end, { desc = "oil.nvim: Open Working Directory" })
