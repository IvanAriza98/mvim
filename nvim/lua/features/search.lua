
local M = {}

local fzf = require("fzf-lua")

function M.setup()
    fzf.setup({
        winopts = {
            height = 0.85,
            width = 0.85,
            preview = {
                layout = "flex",
                vertical = "down:45%",
            },
        },
    })

    local map = vim.keymap.set

    -- Files
    map("n", "<leader>ff", fzf.files, {
        desc = "Find files",
    })

    -- Search text
    map("n", "<leader>fg", fzf.live_grep, {
        desc = "Live grep",
    })

    -- Search word under cursor
    map("n", "<leader>fw", fzf.grep_cword, {
        desc = "Search word under cursor",
    })

    -- Buffers
    map("n", "<leader>fb", fzf.buffers, {
        desc = "Find buffers",
    })

    -- Recent files
    map("n", "<leader>fr", fzf.oldfiles, {
        desc = "Recent files",
    })

    -- Help
    map("n", "<leader>fh", fzf.help_tags, {
        desc = "Find help",
    })
end

return M

