
-- lua/features/dashboard/init.lua
local M = {}

local function save_window_options(win)
    return {
        number = vim.wo[win].number,
        relativenumber = vim.wo[win].relativenumber,
        signcolumn = vim.wo[win].signcolumn,
        wrap = vim.wo[win].wrap,
        cursorline = vim.wo[win].cursorline,
        cursorcolumn = vim.wo[win].cursorcolumn,
    }
end

local function set_dashboard_options(win)
    vim.wo[win].number = false
    vim.wo[win].relativenumber = false
    vim.wo[win].signcolumn = "no"
    vim.wo[win].wrap = false
    vim.wo[win].cursorline = false
    vim.wo[win].cursorcolumn = false
end

local function restore_window_options(win, options)
    if not vim.api.nvim_win_is_valid(win) then
        return
    end

    for option, value in pairs(options) do
        vim.wo[win][option] = value
    end
end

function M.open()
    if vim.fn.argc() > 0 then
        return
    end

    local win = vim.api.nvim_get_current_win()
    local buf = vim.api.nvim_create_buf(false, true)

    local width = vim.api.nvim_win_get_width(win)
    local height = vim.api.nvim_win_get_height(win)

    local box_width = 56
    local inner_width = box_width - 2

    local lines = {}
    local highlights = {}

    -- Dashboard layout
    local function add_line(content, group, align)
        content = content or ""

        local text_width = vim.fn.strdisplaywidth(content)
        local padding = 0

        if align == "center" then
            padding = math.max(
                0,
                math.floor((inner_width - text_width) / 2)
            )
        end

        local line = "|" .. string.rep(" ", padding)
            .. content
            .. string.rep(" ", math.max(
                0,
                inner_width - padding - text_width
            ))
            .. "|"

        table.insert(lines, line)

        if group then
            table.insert(highlights, {
                row = #lines - 1,
                group = group,
                start_col = 0,
                end_col = #line,
            })
        end

        return #lines - 1
    end

    -- Header
    local cwd = vim.fn.fnamemodify(vim.fn.getcwd(), ":~")

    add_line("", nil, "center")
    add_line("M I N I M A L", "Title", "center")
    add_line("NVIM DEVELOPMENT ENVIRONMENT", "Comment", "center")
    add_line("", nil, "center")
    add_line(cwd, "Directory", "center")
    add_line("", nil, "center")

    -- Center dashboard
    local top = math.max(0, math.floor((height - #lines) / 2))
    local left = math.max(0, math.floor((width - box_width) / 2))

    local content = {}

    for _ = 1, top do
        table.insert(content, "")
    end

    for _, line in ipairs(lines) do
        table.insert(content, string.rep(" ", left) .. line)
    end

    -- Create dashboard buffer
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, content)
    vim.api.nvim_win_set_buf(win, buf)

    vim.bo[buf].buftype = "nofile"
    vim.bo[buf].bufhidden = "wipe"
    vim.bo[buf].modifiable = false
    vim.bo[buf].filetype = "dashboard"

    -- Save and configure window options
    local previous_options = save_window_options(win)

    set_dashboard_options(win)

    -- Restore original options when leaving dashboard
    vim.api.nvim_create_autocmd("BufLeave", {
        buffer = buf,
        once = true,
        callback = function()
            vim.schedule(function()
                if not vim.api.nvim_win_is_valid(win) then
                    return
                end

                if vim.api.nvim_win_get_buf(win) == buf then
                    return
                end

                restore_window_options(win, previous_options)
            end)
        end,
    })

    -- Apply highlights
    local ns = vim.api.nvim_create_namespace("minimal-dashboard")

    for _, hl in ipairs(highlights) do
        vim.api.nvim_buf_add_highlight(
            buf,
            ns,
            hl.group,
            hl.row + top,
            hl.start_col + left,
            hl.end_col == -1 and -1 or hl.end_col + left
        )
    end
end

function M.home()
    local home = vim.fn.expand("~")
    vim.cmd.cd(vim.fn.fnameescape(home))
    M.open()
end

function M.setup()
    vim.api.nvim_create_autocmd("VimEnter", {
        callback = function()
            M.open()
        end,
        desc = "Open minimal dashboard",
    })

    vim.api.nvim_create_user_command("Home", function()
        M.home()
    end, {
        desc = "Go to home directory",
    })

    vim.keymap.set("n", "<leader>h", "<cmd>Home<CR>", {
        desc = "Go to home",
    })
end

return M

