vim.pack.add({ "https://github.com/folke/flash.nvim" })

require("flash").setup({
  modes = {
    -- f/F/t/T/;/, は Neovim 標準の動作を残す
    char = { enabled = false },
  },
})

vim.keymap.set({ "n", "x", "o" }, "s", function()
  require("flash").jump()
end, { desc = "flash.nvim: Jump" })

vim.keymap.set("o", "r", function()
  require("flash").remote()
end, { desc = "flash.nvim: Remote" })
