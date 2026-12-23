return {
    cmd = { "lua-language-server" },
    filetypes = { "lua" },
    root_makers = {
        ".luarc.json",
        ".luarc.jsonc",
        ".luacheckrc",
        ".stylua.toml",
        "stylua.toml",
        ".git",
    },

    settings = {
        Lua = {
            runtime = {
                version = "LuaJIT", 
            },

            diagnostics = {
                globals = { "vim" },
            },

            workspace = {
                checkThirdParty = false,
                library = vim.api.nvim_get_runtime_file("", true),
            },

            telemetry = {
                enable = false,
            },
        },
    },
}
