local opt = vim.opt

opt.number = true
opt.relativenumber = true
opt.cursorline = true
opt.signcolumn = "yes"
opt.laststatus = 3
opt.pumblend = 15
opt.pumheight = 10

opt.ignorecase = true
opt.smartcase = true
opt.hlsearch = true
opt.incsearch = true

opt.tabstop = 4
opt.softtabstop = 4
opt.shiftwidth = 4
opt.expandtab = true
opt.autoindent = true
opt.smartindent = true

opt.undofile = true
opt.swapfile = false
opt.backup = false
opt.autoread = true

-- leader はプラグインの読み込みより先に確定させる
vim.g.mapleader = " "
vim.g.maplocalleader = "\\"

-- 補完は Neovim 内蔵の機能を使うのでプラグイン不要
opt.completeopt = { "menu", "menuone", "noselect", "popup", "fuzzy" }
opt.complete = { ".", "w", "b", "o" }
vim.o.autocomplete = true
vim.o.autocompletedelay = 200
