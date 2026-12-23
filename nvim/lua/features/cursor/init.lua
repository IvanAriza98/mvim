local M = {}

local palette = {
    bg = "#2B3339",

    normal = "#FFFFFF",
    insert = "#DBBC7F",
    visual = "#D699B6",
    command = "#7FBBB3",
    replace = "#E67E80",
    operator = "#83C092",
}

function M.setup()
    vim.opt.termguicolors = true

    -- Cursor highlights
    for name, color in pairs(palette) do
        if name ~= "bg" then
            vim.api.nvim_set_hl(0, "Cursor" .. name:gsub("^%l", string.upper), {
                fg = palette.bg,
                bg = color,
            })
        end
    end

    -- Cursor configuration
    vim.opt.guicursor = {
        "n:block-Cursornormal",
        "v:block-Cursorvisual",
        "V:block-Cursorvisual",
        "i:block-Cursorinsert",
        "c:block-Cursorcommand",
        "R:block-Cursorreplace",
        "o:block-Cursoroperator",
    }
end

return M
