-- lua/core/keymaps.lua

vim.g.mapleader = " "

-- Open native explorer
vim.keymap.set("n", "<leader>e", function()
    local file = vim.api.nvim_buf_get_name(0)

    local dir = file ~= ""
        and vim.fn.fnamemodify(file, ":p:h")
        or vim.fn.getcwd()

    vim.cmd("edit " .. vim.fn.fnameescape(dir))
end, {
    desc = "Open explorer at current file",
})

-- Save
vim.keymap.set("n", "s", "<cmd>write<CR>")
-- Close current buffer
vim.keymap.set("n", "qq", "<cmd>bd!<CR>")
-- Quit
vim.keymap.set("n", "qa", "<cmd>qa<CR>")

-- Multicursor: vertical placement
vim.keymap.set("n", "<C-j>", "Qj1q=", {
    desc = "Add cursor below",
})
vim.keymap.set("n", "<C-k>", "Qk1q=", {
    desc = "Add cursor above",
})

-- TODO: Multicursor: manual cursor with follow mode ( don't work :( )
-- vim.keymap.set("n", "<C-q>", "Q1q=", {
--     desc = "Add manual cursor with follow",
-- })

-- Restart nvim
vim.keymap.set("n", "<F5>", "<cmd>restart<CR>")

-- Clear search highlights and multicursors
local mc_ns = vim.api.nvim_create_namespace("nvim.multicursor")

vim.keymap.set("n", "<Esc>", function()
    -- Clear search highlights
    vim.cmd("nohlsearch")

    -- Clear all multicursors in current buffer
    vim.api.nvim_buf_clear_namespace(0, mc_ns, 0, -1)

    -- Redraw
    vim.cmd("redraw")
end, {
    desc = "Clear search highlights and multicursors",
})



