local M = {}

-- Get the directory currently displayed
function M.current_dir(buf)
    return vim.fs.normalize(vim.api.nvim_buf_get_name(buf))
end

-- Get the entry under the cursor
function M.current_entry(buf)
    local row = vim.api.nvim_win_get_cursor(0)[1]
    local name = vim.api.nvim_buf_get_lines(buf, row -1, row, false)[1]

    if not name or name == "" then
	return nil
    end

    return vim.fs.normalize(vim.fs.joinpath(M.current_dir(buf), name))
end

-- Open entry under cursor
function M.open()
    vim.cmd("normal! <CR>")
end

-- Close explorer buffer
function M.close()
    vim.cmd("bdlete")
end

-- Go back to the parent buffer
function M.parent()
    vim.cmd("edit ..")
end

-- Refresh current directory
function M.refresh(buf)
    if not vim.api.nvim_buf_is_valid(buf) then
	return
    end

    vim.cmd("edit")
end

return M
