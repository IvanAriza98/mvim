-- lua/features/lsp/keymaps.lua


local M = {}

function M.setup()
    vim.api.nvim_create_autocmd("LspAttach", {
        group = vim.api.nvim_create_augroup(
            "UserLspKeymaps",
            { clear = true }
        ),

        callback = function(args)
            local opts = {
                buffer = args.buf,
                silent = true,
            }

            local map = vim.keymap.set

            map("n", "gd", vim.lsp.buf.definition, opts)
            map("n", "gD", vim.lsp.buf.declaration, opts)
            map("n", "gr", vim.lsp.buf.references, opts)
            map("n", "gi", vim.lsp.buf.implementation, opts)

            map("n", "K", vim.lsp.buf.hover, opts)

            map("n", "<leader>rn", vim.lsp.buf.rename, opts)
            map("n", "<leader>ca", vim.lsp.buf.code_action, opts)

            map("n", "<leader>ds", vim.lsp.buf.document_symbol, opts)
            map("n", "<leader>ws", vim.lsp.buf.workspace_symbol, opts)
        end,
    })
end

return M

