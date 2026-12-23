local M = {}

function M.setup()
    require("mini.completion").setup({
        delay = {
            completion = 100,
            info = 500,
            signature = 500,
        },
    })
end

return M
