-- lua/features/explorer/selection.lua

local M = {}

-- Private state
local items = {}

-- Name space for visual selection indicators
M.namespace = vim.api.nvim_create_namespace("explorer_selection")

-- Normalize filesystem paths
local function normalize(path)
    return vim.fs.normalize(path)
end

-- Toggle file selection
function M.toggle(path)
    if items[path] then
        items[path] = nil
    else
        items[path] = true
    end
end

-- Check whether a path is selected
function M.is_selected(path)
    return items[normalize(path)] == true
end

-- Return selected paths in deterministic order
function M.get()
    local result = {}

    for path in pairs(items) do
        table.insert(result, path)
    end

    table.sort(result)
    return result
end

-- Clear all selections
function M.clear(buf)
    items = {}
    
    if buf and vim.api.nvim_buf_is_valid(buf) then
	M.refresh(buf)
    end
end

-- Refresh visual selection indicators
function M.refresh(buf)
    if not vim.api.nvim_buf_is_valid(buf) then
	return
    end
   
    -- Remove previous decorations
    vim.api.nvim_buf_clear_namespace(buf, M.namespace, 0, -1)

    -- Get current directory and buffer contents
    local dir = vim.api.nvim_buf_get_name(buf)
    local lines = vim.api.nvim_buf_get_lines(buf, 0, -1, false)

    -- Recreate selection indicators
    for i, name in ipairs(lines) do
        local path = vim.fs.joinpath(dir, name)

        if M.is_selected(path) then
            vim.api.nvim_buf_set_extmark(buf, M.namespace, i - 1, 0, {
                sign_text = "●",
                sign_hl_group = "DiagnosticInfo",
                priority = 100,
            })
        end
    end
end

return M

