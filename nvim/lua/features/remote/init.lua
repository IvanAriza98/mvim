-- lua/features/remote/init.lua
local M = {}

local config_dir = vim.fn.stdpath("config")
local remote_dir =  config_dir .. "/scripts/remote"

local config_file = remote_dir .. "/config.json"
local remote_script = remote_dir .. "/remote.py"

local function select_connection(callback)
    local ok, config = pcall(function()
        local content = table.concat(vim.fn.readfile(config_file), "\n")
        return vim.json.decode(content)
    end)

    if not ok then
        vim.notify(
            "unable to load Remote Manager configuration: " .. config,
            vim.log.levels.ERROR
        )
        return
    end

    local connections = {}

    for _, connection in ipairs(config.connections or {}) do
        if connection.type == "ssh" then
            table.insert(connections, connection)
        end
    end

    if #connections == 0 then
        vim.notify("No SSH connections configured", vim.log.levels.WARN)
        return
    end

    vim.ui.select( connections, {
        prompt = "select SSH connection: ",
        format_item = function(connection)
            return string.format(
                "%s (%s@%s)",
                connection.name or connection.id,
                connection.user or "",
                connection.host or ""
            )
        end,
    }, function(connection)
        if connection then
            callback(connection)
        end
    end)
end

local function run_remote(args, callback)
    local command = {
        "python3",
        remote_script,
    }

    vim.list_extend(command, args)

    if vim.fn.executable("python3") ~= 1 then
        vim.notify("Python3 not found", vim.log.levels.ERROR)
        return
    end

    if vim.fn.filereadable(remote_script) ~= 1 then
        vim.notify("Remote Manager script not found", vim.log.levels.ERROR)
        return
    end

    return vim.system(command, {}, function(result)
        vim.schedule(function()
            if result.code ~= 0 then
                vim.notify(
                    result.stderr ~= "" and result.stderr or "Remote Manager failed",
                    vim.log.levels.ERROR
                )
            elseif callback then
                callback(result)
            end
        end)
    end)
end

local function send_file()
    local bufnr = vim.api.nvim_get_current_buf()
    local file = vim.api.nvim_buf_get_name(bufnr)

    if file == "" then
        vim.notify("No file to send", vim.log.levels.WARN)
        return
    end

    if vim.bo[bufnr].buftype ~= "" then
        vim.notify("Current buffer is not a regular file", vim.log.levels.WARN)
        return
    end

    local ok, err = pcall(function()
        vim.api.nvim_buf_call(bufnr, function()
            if vim.bo[bufnr].modified then
                vim.cmd.write()
            end
        end)
    end)

    if not ok then
        vim.notify(err, vim.log.levels.ERROR)
        return
    end

    select_connection(function(connection)
        run_remote({
            "send",
            connection.id,
            file,
        }, function()
            vim.notify(
                "File transferred to " .. connection.name,
                vim.log.levels.INFO
            )
        end)
    end)
end

local function connect_remote(connection_id, position)
    if vim.fn.executable("python3") ~= 1 then
        vim.notify("Python3 not found", vim.log.levels.ERROR)
        return
    end

    if vim.fn.filereadable(remote_script) ~= 1 then
        vim.notify("Remote Manager script not found", vim.log.levels.ERROR)
        return
    end

    local command = {
        "python3",
        remote_script,
        "connect",
        connection_id,
    }

    if position == "right" then
        vim.cmd("botright vertical new")
    elseif position == "left" then
        vim.cmd("topleft vertical new")
    elseif position == "top" then
        vim.cmd("topleft new")
    elseif position == "bottom" then
        vim.cmd("botright new")
    else
        vim.cmd("enew")
    end

    local job = vim.fn.termopen(command)
    if job <= 0 then
        vim.notify("Failed to start remote terminal", vim.log.levels.ERROR)
        return
    end
    vim.cmd.startinsert()
end

local function select_and_connect(position)
    select_connection(function(connection)
        connect_remote(connection.id, position)
    end)
end

function M.setup()
    vim.api.nvim_create_user_command("RemoteList", function()
        run_remote({ "list" }, function(result)
            vim.notify(result.stdout, vim.log.levels.INFO)
        end)
    end, { desc = "List remote connections" })

    vim.api.nvim_create_user_command("RemoteConnect", function()
        select_and_connect()
    end, { desc = "Connect to remote host (current buffer)" })

    vim.api.nvim_create_user_command("RemoteConnectRight", function()
        select_and_connect("right")
    end, { desc = "Connect to remote host (right buffer)" })

    vim.api.nvim_create_user_command("RemoteConnectLeft", function()
        select_and_connect("left")
    end, { desc = "Connect to remote host (left buffer)" })

    vim.api.nvim_create_user_command("RemoteConnectTop", function()
        select_and_connect("top")
    end, { desc = "Connect to remote host (top buffer)" })

    vim.api.nvim_create_user_command("RemoteConnectBottom", function()
        select_and_connect("bottom")
    end, { desc = "Connect to remote host (bottom buffer)" })

    vim.api.nvim_create_user_command("RemoteSend", function()
        send_file()
    end,{ desc = "Send current file to remote host" })

    -- Keymaps
    vim.keymap.set("n", "<leader>rf", "<cmd>RemoteSend<CR>", {
        desc = "Remote: Send current file"
    })

    vim.keymap.set("n", "<leader>rc", "<cmd>RemoteConnect<CR>", {
        desc = "Remote: Connect in current window",
    })

    vim.keymap.set("n", "<leader>rl", "<cmd>RemoteConnectRight<CR>", {
        desc = "Remote: Connect right",
    })

    vim.keymap.set("n", "<leader>rh", "<cmd>RemoteConnectLeft<CR>", {
        desc = "Remote: Connect left",
    })

    vim.keymap.set("n", "<leader>rk", "<cmd>RemoteConnectTop<CR>", {
        desc = "Remote: Connect top",
    })

    vim.keymap.set("n", "<leader>rj", "<cmd>RemoteConnectBottom<CR>", {
        desc = "Remote: Connect bottom",
    })

    vim.keymap.set("n", "<leader>ri", "<cmd>RemoteList<CR>", {
        desc = "Remote: List connections"
    })

    -- Terminal
    vim.keymap.set("t", "<C-q>", [[<C-\><C-n>]], {
        desc = "Terminal: Exit terminal mode",
    })

end

return M
