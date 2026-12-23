# Neovim
- Version: 0.13.0
- Operating System: NixOS

# Dependencies
## fzf-lua
- fz
- ripgrep
- fd

## LSP
- lua_ls    -> lua-language-server
- bashd     -> bash-language-server
- pyright   -> pyright
- clangd    -> clang-tools


# Explorer (nativo)
- Se hace uso de dir.lua. Se añade funcionalidad para poder añadir, eliminar ficheros y directorios
Poder desplazarse con jk, ir hacia atras con h y entrar a un fichero o directorio con l
- TODO: se implementará una forma de transferir ficheros y directorios a conexiones remotas (SSH)

# Plugins (vim.pack)
- mini.completion, sirve para auto-completados
- mini.pairs, sirve para completar pares de elementos como "", {}, (), '', ``
- fzf-lua, sirve para hacer busquedas optimizadas tanto de ficheros como realizar greps sobre ficheros

# Colorscheme
added everest hard. It's possible to config in `lua/features/colorscheme/init.lua`


