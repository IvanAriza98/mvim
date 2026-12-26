
local M = {}

local git = require("features.statusline.git")

local palette = {
    bg = "#2B3339",
    bg1 = "#343F44",
    bg2 = "#3D484D",

    fg = "#D3C6AA",
    green = "#A7C080",
    aqua = "#7FBBB3",
    yellow = "#DBBC7F",
}

local function highlights()
    vim.api.nvim_set_hl(0, "StatusLine", {
        fg = palette.fg,
        bg = palette.bg,
    })

    vim.api.nvim_set_hl(0, "StatusLineFile", {
        fg = palette.fg,
        bg = palette.bg,
        bold = true,
    })

    vim.api.nvim_set_hl(0, "StatusLineMeta", {
        fg = palette.aqua,
        bg = palette.bg,
    })

    vim.api.nvim_set_hl(0, "StatusLineGit", {
        fg = palette.green,
        bg = palette.bg,
    })

    vim.api.nvim_set_hl(0, "StatusLineInfo", {
        fg = palette.fg,
        bg = palette.bg,
    })

    vim.api.nvim_set_hl(0, "StatusLinePosition", {
        fg = palette.yellow,
        bg = palette.bg,
        bold = true,
    })
end

-- Window and buffer context
local function context()
    local win = vim.g.statusline_winid

    if not win or not vim.api.nvim_win_is_valid(win) then
        win = vim.api.nvim_get_current_win()
    end

    return {
        win = win,
        buf = vim.api.nvim_win_get_buf(win),
    }
end

-- Filename
local function filename(ctx)
    local name = vim.fn.fnamemodify(
        vim.api.nvim_buf_get_name(ctx.buf),
        ":t"
    )

    if name == "" then
        name = "[No Name]"
    end

    name = name:gsub("%%", "%%%%")

    local modified = vim.bo[ctx.buf].modified and " [+]" or ""
    local readonly = vim.bo[ctx.buf].readonly and " [RO]" or ""

    return "%#StatusLineFile# 󰈔 "
        .. name .. modified .. readonly .. " "
end

-- File size
local function file_size(ctx)
    local lines = vim.api.nvim_buf_line_count(ctx.buf)
    local bytes = vim.api.nvim_buf_get_offset(ctx.buf, lines)

    local size

    if bytes < 1024 then
        size = string.format("%d B", bytes)
    elseif bytes < 1024 * 1024 then
        size = string.format("%.1f KB", bytes / 1024)
    else
        size = string.format("%.1f MB", bytes / (1024 * 1024))
    end

    return "%#StatusLineInfo# " .. size .. " "
end

-- LSP diagnostics
local function diagnostics(ctx)
    local counts = vim.diagnostic.count(ctx.buf)

    local parts = {}

    local symbols = {
        [vim.diagnostic.severity.ERROR] = {
            icon = "",
            -- icon = "󰅚",
            group = "DiagnosticError",
        },
        [vim.diagnostic.severity.WARN] = {
            icon = "",
            -- icon = "󰀪",
            group = "DiagnosticWarn",
        },
        [vim.diagnostic.severity.INFO] = {
            icon = "",
            -- icon = "󰋽",
            group = "DiagnosticInfo",
        },
        [vim.diagnostic.severity.HINT] = {
            icon = "",
            -- icon = "󰌶",
            group = "DiagnosticHint",
        },
    }

    for severity, item in pairs(symbols) do
        local count = counts[severity] or 0

        if count >= 0 then
            table.insert(
                parts,
                "%#" .. item.group .. "#"
                    .. item.icon .. " " .. count
            )
        end
    end

    if #parts == 0 then
        return ""
    end

    return table.concat(parts, " ") .. " %#StatusLine#"
end

-- Encoding
local function encoding(ctx)
    local value = vim.bo[ctx.buf].fileencoding

    if value == "" then
        value = vim.o.encoding
    end

    return "%#StatusLineMeta# " .. value:upper() .. " "
end

-- File format
local function fileformat(ctx)
    return "%#StatusLineMeta# "
        .. vim.bo[ctx.buf].fileformat:upper() .. " "
end

-- Git branch
local function git_branch(ctx)
    local branch = git.get(ctx.buf)

    if not branch then
        return "%#StatusLineGit# 󰊢 No git "
    end

    return "%#StatusLineGit# 󰊢 "
        .. branch:gsub("%%", "%%%%") .. " "
end

-- Cursor position
local function position(ctx)
    local cursor = vim.api.nvim_win_get_cursor(ctx.win)
    local line = cursor[1]

    local column = vim.api.nvim_win_call(ctx.win, function()
        return vim.fn.virtcol(".")
    end)

    local total = vim.api.nvim_buf_line_count(ctx.buf)
    local progress = math.floor(line / math.max(total, 1) * 100)

    return "%#StatusLineInfo# "
        -- .. total .. " lines "
        .. "%#StatusLinePosition# "
        .. line .. ":" .. column .. " "
        .. progress .. "%% "
end

-- Render
function M.render()
    local ctx = context()

    return table.concat({
        file_size(ctx),
        filename(ctx),
        position(ctx),
        "%=",
        diagnostics(ctx),
        "%=",
        encoding(ctx),
        fileformat(ctx),
        git_branch(ctx),
        "%#StatusLine#",
    })
end

function M.setup()
    highlights()
    git.setup()

    vim.o.laststatus = 2
    vim.o.statusline = "%!v:lua.Statusline.render()"

    local group = vim.api.nvim_create_augroup(
        "StatuslineUpdate",
        { clear = true }
    )

    vim.api.nvim_create_autocmd({
        "DiagnosticChanged",
        "TextChanged",
        "TextChangedI",
        "BufWritePost",
    }, {
        group = group,
        callback = function()
            vim.cmd("redrawstatus")
        end,
    })
end

_G.Statusline = M

return M

