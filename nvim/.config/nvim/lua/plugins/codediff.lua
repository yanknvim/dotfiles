vim.pack.add({ "https://github.com/esmuellert/codediff.nvim" })

require("codediff").setup({})

vim.keymap.set("n", "<Leader>d", function()
    vim.cmd("CodeDiff")
end, { desc = "CodeDiff: Show" })
