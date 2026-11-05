local g    = vim.g
local cmd  = vim.cmd
local iter = vim.iter

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

cmd "colorscheme darkppuccin"

g.submode        = ""
g.mapleader      = " "
g.maplocalleader = ","
g.backdrop_wins  = { "terminal" }

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

iter {
        "dir",
        "difftool",
        "editorconfig",
        "ft-shada",
        "man.lua",
        "matchit",
        "matchparen",
        "netrw",
        "zip",
        "package-cfilter",
        "package-justify",
        "package-nohlsearch",
        "package-spellfile",
        "package-termdebug",
        "package-tohtml",
        "package-undotree",
        "pi_gzip.txt",
        "pi_msgpack.txt",
        "pi_paren.txt",
        "pi_spec.txt",
        "pi_swapmouse",
        "pi_tar.txt",
        "pi_tutor.txt",
        "old-zip",
}:each (function(_) vim.g["loaded_".._] = 1 end)

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

req
"core"
    "options"
    "lazy"
    { "commands", "CmdlineEnter" }
    { "keymaps", "BufReadPost" }
    { "lsp", "BufReadPost" }
    "autocmds"
