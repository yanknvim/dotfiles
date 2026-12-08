local order = {
    "colorscheme",

    "mini",
    "which_key",
    "lsp",
    "fzf",
    "git",
    "codediff",
    "flash",
    "oil",
    "toggleterm",
    "treesitter",
}

for _, name in ipairs(order) do
    require("plugins." .. name)
end
