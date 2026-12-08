vim.pack.add({ "https://github.com/ibhagwan/fzf-lua" })

vim.keymap.set("n", "<Leader>ff", function()
    require("fzf-lua").files()
end, { desc = "fzf-lua: Files" })

vim.keymap.set("n", "<Leader>fb", function()
    require("fzf-lua").buffers()
end, { desc = "fzf-lua: Buffers" })

vim.keymap.set("n", "<Leader>fg", function()
    require("fzf-lua").live_grep()
end, { desc = "fzf-lua: Live Grep" })

vim.keymap.set("n", "<Leader>fh", function()
    require("fzf-lua").git_hunks()
end, { desc = "fzf-lua: Git Hunks" })
