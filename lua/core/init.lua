local g   = vim.g
local fn  = vim.fn
local cmd = vim.cmd

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

cmd "colorscheme darkppuccin"

g.mapleader              = " "
g.maplocalleader         = ","
g.backdrop_wins          = { "dropbar_menu", "Glance", "rip-substitute", "terminal" }
g.loaded_nvim_dir_plugin = 1
g.nproc                  = tonumber (fn.system { "nproc" }) - 1

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

req
"core"
    "options"
    "lazy"
    { "commands", "CmdlineEnter" }
    { "keymaps", "BufReadPost" }
    { "lsp", "BufReadPost" }
    "autocmds"
