-- lua/features/explorer/init.lua

local M = {}

local selection = require("features.explorer.selection")
local clipboard = require("features.explorer.clipboard")
local operations = require("features.explorer.operations")
local navigation = require("features.explorer.navigation")

-- Get selected entries or current entry
local function get_targets(buf)
    local selected = selection.get()

    if #selected > 0 then
        return selected
    end

    local path = navigation.current_entry(buf)
    return path and { path } or {}
end

-- Create new entries
local function create_entry(buf, is_directory)
    local prompt = is_directory
    	and "New directory: "
	or "New file: "

    vim.ui.input({prompt = prompt}, function(name)
	if not name or name == "" then
	    return
	end

	local path = vim.fs.joinpath(navigation.current_dir(buf), name)
	
	local ok, err
	if is_directory then
	    ok, err = operations.create_directory(path)
	else
	    ok, err = operations.create_file(path)
	end

	if not ok then
	    vim.notify(err, vim.log.levels.ERROR)
	    return
        end

	vim.cmd("edit")
	vim.notify((is_directory and "Directory" or "File") .. " created", vim.log.levels.INFO)
    end
    )
end

-- Configure buffer keymaps
local function setup_keymaps(buf)
    local opts = {
	buffer = buf,
	silent = true,
	desc = "Explorer",
    }

    -- Navigation 
    vim.keymap.set("n", "j", "j", opts)
    vim.keymap.set("n", "k", "k", opts)

    vim.keymap.set("n", "l", "<CR>", {
	buffer = buf,
	silent = true,
	remap = true,
    })

    vim.keymap.set("n", "h", navigation.parent, opts)
    vim.keymap.set("n", "q", navigation.close, opts)


    vim.keymap.set("n", "<Space>", function()
	local path = navigation.current_entry(buf)

	if path then
	   selection.toggle(path)
	   selection.refresh(buf)

	   vim.cmd("redraw!")
   	end
    end, opts)

    vim.keymap.set("n", "<Esc>", function()
	selection.clear(buf)
    end, opts)

    -- Copy
    vim.keymap.set("n", "yy", function()
	local paths = get_targets(buf)
	
	if #paths > 0 then
	    clipboard.copy(paths, false)
	end
    end, opts)

    -- Delete
    vim.keymap.set("n", "dd", function()
	local paths = get_targets(buf)
	
	if #paths == 0 then
	    return
	end

	local choice = vim.fn.confirm(
		string.format("¿Delete %d element(s)?", #paths),
		"&Yes\n&No",
		2
	)

	if choice ~= 1 then
	    return
	end

	local ok, err = operations.delete(paths)

	if not ok then
	    vim.notify(err, vim.log.levels.ERROR)
	    return
	end

	selection.clear(buf)
	vim.cmd("edit")
	vim.notify("Elements deleted", vim.log.levels.INFO)
    end, opts)

    -- Paste
    vim.keymap.set("n", "p", function()
	clipboard.paste(navigation.current_dir(buf))
    end, opts)

    -- Create file
    vim.keymap.set("n", "a", function()
	create_entry(buf, false)
    end, opts)

    -- Create directory
    vim.keymap.set("n", "A", function()
	create_entry(buf, true)
    end, opts)

end

-- Configure buffer keymaps
function M.setup()
    vim.api.nvim_create_autocmd("FileType", {
        pattern = "directory",

        callback = function(args)
            local buf = args.buf
            
            -- Remove explorer buffer when abandoned
            vim.bo[buf].bufhidden = "wipe"

	        setup_keymaps(buf)
	        selection.refresh(buf)
        end,
    })

    -- Restore selection indicators after directory reload
    vim.api.nvim_create_autocmd("User", {
        pattern = "DirReadPost",
        callback = function(args)
	    local buf = vim.api.nvim_get_current_buf()

            if vim.api.nvim_buf_is_valid(buf) then
                selection.refresh(buf)
            end
        end,
    })
end

return M

