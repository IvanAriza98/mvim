
local M = {}

local uv = vim.uv

local function exists(path)
    return uv.fs_lstat(path) ~= nil
end

-- Copia archivos, directorios y enlaces simbólicos.
local function copy_path(src, dst)
    local stat = uv.fs_lstat(src)

    if not stat then
        return nil, "No existe el origen: " .. src
    end

    if exists(dst) then
        return nil, "Ya existe el destino: " .. dst
    end

    if stat.type == "link" then
        local target, err = uv.fs_readlink(src)
        if not target then
            return nil, err
        end
        return uv.fs_symlink(target, dst)
    end

    if stat.type == "directory" then
        local ok, err = uv.fs_mkdir(dst, 493)
        if not ok then
            return nil, err
        end

        local scan, scan_err = uv.fs_scandir(src)
        if not scan then
            return nil, scan_err
        end

        while true do
            local name = uv.fs_scandir_next(scan)
            if not name then
                break
            end

            local child_src = vim.fs.joinpath(src, name)
            local child_dst = vim.fs.joinpath(dst, name)

            local copied, copy_err = copy_path(child_src, child_dst)
            if not copied then
                return nil, copy_err
            end
        end

        return true
    end

    return uv.fs_copyfile(src, dst)
end

local function notify(message, level)
    vim.notify(message, level or vim.log.levels.INFO)
end

local clipboard = {}
local cut_mode = false

function M.copy(paths, cut)
    clipboard = paths
    cut_mode = cut

    notify(
        string.format(
            "%d elemento(s) %s",
            #paths,
            cut and "cortado(s)" or "copiado(s)"
        )
    )
end

function M.paste(destination)
    if #clipboard == 0 then
        notify("El portapapeles está vacío", vim.log.levels.WARN)
        return
    end

    local completed = 0

    for _, src in ipairs(clipboard) do
        local name = vim.fs.basename(src)
        local dst = vim.fs.joinpath(destination, name)

        if vim.fs.normalize(src) == vim.fs.normalize(dst) then
            goto continue
        end

        if exists(dst) then
            notify("Ya existe: " .. dst, vim.log.levels.WARN)
            goto continue
        end

        local ok, err

        if cut_mode then
            ok, err = uv.fs_rename(src, dst)

            -- Si rename falla (por ejemplo, entre discos),
            -- intentamos copiar y eliminar el origen.
            if not ok then
                ok, err = copy_path(src, dst)

                if ok then
                    local removed, remove_err = remove_path(src)
                    if not removed then
                        ok, err = nil, remove_err
                    end
                end
            end
        else
            ok, err = copy_path(src, dst)
        end

        if ok then
            completed = completed + 1
        else
            notify("Error: " .. tostring(err), vim.log.levels.ERROR)
        end

        ::continue::
    end

    if cut_mode and completed == #clipboard then
        clipboard = {}
        cut_mode = false
    end

    notify(string.format("Pegados: %d elemento(s)", completed))

    vim.cmd("edit")
end

return M

