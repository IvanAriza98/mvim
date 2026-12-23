-- lua/core/options.lua

-- Line numbers
vim.opt.number = true
vim.opt.relativenumber = true

-- Tabs and indentation
vim.opt.expandtab = true
vim.opt.tabstop = 4
vim.opt.shiftwidth = 4
vim.opt.softtabstop = 4
vim.opt.smartindent = true

-- Display
vim.opt.cursorline = true
vim.opt.signcolumn = "yes"
vim.opt.wrap = false

-- Search
vim.opt.ignorecase = true
vim.opt.smartcase = true

-- UI
vim.opt.termguicolors = true
vim.opt.scrolloff = 8
vim.opt.sidescrolloff = 8

-- Files
vim.opt.undofile = true
vim.opt.swapfile = false

-- Cursor
vim.opt.follow = true
vim.opt.guicursor = {
    "n-v-c:block",
    "i-ci-ve:block",
    "r-cr:block",
    "o:block"
}
