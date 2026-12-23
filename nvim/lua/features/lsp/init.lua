local M = {}

local capabilities = require("features.lsp.capabilities")
local keymaps = require("features.lsp.keymaps")
local diagnostics = require("features.lsp.diagnostics")

-- Available language servers
local servers = {
    "lua_ls",
    "bashls",
    "clangd",
    "pyright",
}

function M.setup()
    -- Configure client capabilities
    vim.lsp.config("*", {
        capabilities = capabilities.get(),
    })

    -- Configure diagnostics
    diagnostics.setup()

    -- Configure LSP keymaps
    keymaps.setup()

    -- Enable available servers
    vim.lsp.enable(servers)
end

return M
