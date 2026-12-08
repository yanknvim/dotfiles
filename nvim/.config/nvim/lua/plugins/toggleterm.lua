vim.pack.add({ "https://github.com/akinsho/toggleterm.nvim" })

require("toggleterm").setup({
    open_mapping = [[<C-\>]],
    direction = "float",
    shade_terminals = true,
})

local Terminal = require("toggleterm.terminal").Terminal

local lazygit = Terminal:new({
    cmd = "lazygit",
    direction = "float",
    hidden = true,
})

vim.keymap.set("n", "<Leader>lg", function()
    lazygit:toggle()
end, { desc = "Lazygit: Open" })
