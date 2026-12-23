-- init.lua

require("core.plugins")
require("core.options")
require("core.keymaps")
require("core.autocmds")

require("features.colorscheme").setup()
require("features.cursor").setup()

require("mini.pairs").setup()
require("features.lsp").setup()
require("features.search").setup()
require("features.explorer").setup()
require("features.completion").setup()
require("features.statusline").setup()
