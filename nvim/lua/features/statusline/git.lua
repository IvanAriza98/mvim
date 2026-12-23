
local M = {
    cache = {},
}

local function get_directory(buf)
    local name = vim.api.nvim_buf_get_name(buf)

    if name == "" then
        return vim.fn.getcwd()
    end

    return vim.fs.dirname(vim.fn.fnamemodify(name, ":p"))
end

local function find_repository(directory)
    vim.system({
        "git", "-C", directory,
        "rev-parse", "--show-toplevel",
    }, { text = true }, function(result)
        local root

        if result.code == 0 then
            root = vim.trim(result.stdout or "")
        end

        if root == "" then
            root = nil
        end

        vim.schedule(function()
            local entry = M.cache[directory]

            if not entry then
                return
            end

            entry.pending = false
            entry.root = root

            if not root then
                entry.branch = nil
                vim.cmd("redrawstatus")
                return
            end

            M.refresh_repository(root)
        end)
    end)
end

function M.refresh_repository(root)
    local entry = M.cache[root]

    if not entry then
        entry = {
            branch = nil,
            pending = false,
        }
        M.cache[root] = entry
    end

    if entry.pending then
        return
    end

    entry.pending = true

    local function finish(branch)
        vim.schedule(function()
            if M.cache[root] ~= entry then
                return
            end

            entry.branch = branch ~= "" and branch or nil
            entry.pending = false

            vim.cmd("redrawstatus")
        end)
    end

    vim.system({
        "git", "-C", root,
        "branch", "--show-current",
    }, { text = true }, function(result)
        local branch = vim.trim(result.stdout or "")

        if result.code == 0 and branch ~= "" then
            finish(branch)
            return
        end

        -- Detached HEAD
        vim.system({
            "git", "-C", root,
            "rev-parse", "--short", "HEAD",
        }, { text = true }, function(head)
            finish(
                head.code == 0
                    and vim.trim(head.stdout or "")
                    or ""
            )
        end)
    end)
end

function M.refresh(buf)
    buf = buf or vim.api.nvim_get_current_buf()

    if not vim.api.nvim_buf_is_valid(buf) then
        return
    end

    local directory = get_directory(buf)
    local entry = M.cache[directory]

    if entry then
        if entry.root then
            M.refresh_repository(entry.root)
        end

        return
    end

    M.cache[directory] = {
        branch = nil,
        root = nil,
        pending = true,
    }

    find_repository(directory)
end

function M.get(buf)
    buf = buf or vim.api.nvim_get_current_buf()

    if not vim.api.nvim_buf_is_valid(buf) then
        return nil
    end

    local directory = get_directory(buf)
    local entry = M.cache[directory]

    if not entry then
        M.refresh(buf)
        return nil
    end

    if entry.root then
        local repository = M.cache[entry.root]

        return repository and repository.branch or nil
    end

    return nil
end

function M.setup()
    local group = vim.api.nvim_create_augroup("StatuslineGit", {
        clear = true,
    })

    vim.api.nvim_create_autocmd({
        "BufEnter",
        "DirChanged",
        "FocusGained",
    }, {
        group = group,
        callback = function(args)
            local buf = args.buf

            if not vim.api.nvim_buf_is_valid(buf) then
                buf = vim.api.nvim_get_current_buf()
            end

            M.refresh(buf)
        end,
    })

    M.refresh()
end

return M

