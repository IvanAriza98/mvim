local M = {}

function M.setup()
    require("everforest").setup({
        background = "hard",
        transparent_background = false,

        italics = {
            comments = true,
            keywords = false,
            functions = false,
            strings = false,
            variables = false,
        },
    })

    vim.cmd.colorscheme("everforest")
end

return M
