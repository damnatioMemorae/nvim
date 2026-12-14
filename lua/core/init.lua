vim.cmd "colorscheme darkppuccin"

vim.g.submap         = ""
vim.g.mapleader      = " "
vim.g.maplocalleader = ","
vim.g.backdrop_wins  = { "terminal" }
vim.g.shell          = vim.fn.environ ().SHELL

foreach {
        "nvim_dir_plugin",
        "difftool_plugin",
        "editorconfig_plugin",
        "ft-shada_plugin",
        "man.lua_plugin",
        "matchit_plugin",
        "matchparen_plugin",
        "netrw_plugin",
        "zip_plugin",
        "cfilter_plugin",
        "justify_plugin",
        "nohlsearch_plugin",
        "spellfile_plugin",
        "termdebug_plugin",
        "tohtml_plugin",
        "undotree_plugin",
        "pi_gzip_plugin",
        "pi_msgpack_plugin",
        "pi_paren_plugin",
        "pi_spec_plugin",
        "pi_swapmouse_plugin",
        "pi_tar_plugin",
        "pi_tutor_plugin",
        "old-zip_plugin",
} (function(_) vim.g["loaded_".._] = 1 end)

req "core" "options" "lazy" { "commands", "CmdlineEnter" } { "lsp", "BufReadPost" } { "keymaps", "UiEnter" } "autocmds"
