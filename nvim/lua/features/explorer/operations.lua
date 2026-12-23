-- lua/features/explorer/operations.lua

local M = {}

local uv = vim.uv

-- Normalize filesystem paths
local function normalize(path)
    return vim.fs.normalize(path)
end

-- Check whether a path exists
local function exists(path)
    return uv.fs_lstat(path) ~= nil
end

local function is_directory(path)
    local stat = uv.fs_lstat(path)
    return stat and stat.type == "directory"
end

-- Validate source paths
local function validate_paths(paths)
    if type(paths) ~= "table" or #paths == 0 then
	return nil, "No paths provided"
    end

    local result = {}

    for _, path in ipairs(paths) do
	if type(path) ~= "string" or path == "" then
	    return nil, "Invalid path"
	end

	path = normalize(path)
	if not exists(path) then
	    return nil, "Path dose not exist: " .. path
	end

	result[#result + 1] = path
    end

    return result
end

-- Copy a file or directory recursively
local function copy_entry(src, dst)
    local stat = uv.fs_lstat(src)

    if not stat then
	return nil, "Cannont access: " .. src
    end

    if exists(dst) then
	return nil, "Destination already exists: " .. dst
    end

    if stat.type == "file" then
	local ok, err = uv.fs_copyfile(src, dst)
	if not ok then
	    return nil, err
	end

	return true
    end

    if stat.type ~= "directory" then
	return nil, "Unsupported filesystem entry: " ..src
    end

    local ok err = uv.fs_mkdir(dst, stat.mode)

    if not ok then
	return nil, err
    end

    local handle, scan_err = uv.fs_scandir(src)
    if not handle then
	return nil, scan_err
    end

    while true do
	local name, kind = uv.fs_scandir_next(handle)

	if not name then
	    break
	end

	local child_src = vim.fs.joinpath(src, name)
	local child_dst = vim.fs.joinpath(dst, name)

	local copied, copy_err = copy_entry(child_src, child_dst)
	if not copied then
	    return nil, copy_err
	end
    end

    return true
end

-- Copy files and directories into destination
function M.copy(paths, destination)
    local sources, err = validate_paths(paths)
    if not sources then
	return nil, err
    end

    destination = normalize(destination)
    if not is_directory(destination) then
	return nil, "Destination is not a directory"
    end

    for _, src in ipairs(sources) do
	local dst = vim.fs.joinpath(destination, vim.fs.basename(src))

	-- Prevent copying a directory into itself
	if is_directory(src) then
	    local relative = vim.fs.relpath(src, dst)

	    if relative then
		return nil, "Cannot copy a directory into itself"
	    end
	end

	local ok, copy_err = copy_entry(src, dst)
	if not ok then
	    return nil, copy_err
	end
    end

    return true
end

-- Move files and directories into destination
function M.move(paths, destination)
    local sources, err = validate_paths(paths)
    if not sources then
	return nil, err
    end

    destination = normalize(destination)
    if not is_directory(destination) then
	return nil, "Destination is not a directory"
    end

    for _, src in ipairs(sources) do
	local dst = vim.fs.joinpath(destination, vim.fs.basename(src))

	if exists(dst) then
	    return nil, "Destination already exists: " .. dst
	end

	if is_directory(src) then
	    local relative = vim.fs.relpath(src, dst)

	    if relative then
		return nil, "Cannot move a directory into itself"
	    end
	end

	local ok, move_err = uv.fs_rename(src, dst)
	if not ok then
	    return nil, move_err
        end
    end

    return true
end

-- Delete files and directory recursively
function M.delete(paths)
    local sources, err = validate_paths(paths)
    if not sources then
	return nil, err
    end

    for _, path in ipairs(sources) do
	local result = vim.fn.delete(path, "rf")

	if result ~= 0 then
	    return nil, "Failed to delete: " .. path
	end
    end

    return true
end

-- Create an empty file
function M.create_file(path)
    path = normalize(path)

    local fd, err = uv.fs_open(path, "wx", 420)

    if not fd then
        return nil, err
    end

    local ok, close_err = uv.fs_close(fd)

    if not ok then
        return nil, close_err
    end

    return true
end

-- Create a directory
function M.create_directory(path)
    path = normalize(path)

    local ok, err = uv.fs_mkdir(path, 493)

    if not ok then
        return nil, err
    end

    return true
end

-- Remove a file, directory or symbolic link recursively
local function remove_path(path)
    local stat = uv.fs_lstat(path)

    if not stat then
        return nil, "No existe: " .. path
    end

    if stat.type == "directory" then
        local scan, err = uv.fs_scandir(path)

        if not scan then
            return nil, err
        end

        while true do
            local name = uv.fs_scandir_next(scan)

            if not name then
                break
            end

            local child = vim.fs.joinpath(path, name)
            local ok, remove_err = remove_path(child)

            if not ok then
                return nil, remove_err
            end
        end

        return uv.fs_rmdir(path)
    end

    return uv.fs_unlink(path)
end

-- Delete multiple files and directories
function M.delete(paths)
    if type(paths) ~= "table" or #paths == 0 then
        return nil, "No hay elementos para eliminar"
    end

    for _, path in ipairs(paths) do
        local ok, err = remove_path(path)

        if not ok then
            return nil, err
        end
    end

    return true
end


return M
