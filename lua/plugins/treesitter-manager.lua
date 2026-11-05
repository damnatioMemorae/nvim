local T = require "utils.luq".Applicators.thunk

local o    = vim.o
local v    = vim.v
local fn   = vim.fn
local ts   = vim.treesitter
local cmd  = vim.cmd
local path = fn.stdpath "data".."/site/"

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

local function node(nd)
        if ts.get_parser (nil, nil, { error = false }) then
                cmd "normal! o"
                require "vim.treesitter._select"["select_"..nd] (v.count1)
                cmd "normal! o"
        end
end

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
return {
        "romus204/tree-sitter-manager.nvim",
        event = "BufReadPost",
        init  = function()
                o.foldmethod = "expr"
                o.foldexpr   = vim.treesitter.foldexpr
        end,
        keys  = {
                { "m", T (node) "parent", mode = "x" },
                { "M", T (node) "child",  mode = "x" },
        },
        opts  = {
                parser_dir       = path.."parser",
                query_dir        = path.."queries",
                assume_installed = {},
                ensure_installed = {},
                auto_install     = true,
                noauto_install   = {},
                highlight        = true,
                nohighlight      = {},
                languages        = { lua_patterns = { install_info = { url = "https://github.com/OXY2DEV/tree-sitter-lua_patterns" } } },
                nerdfont         = false,
                border           = Border.Default.None,
                min_width        = 60,
                min_height       = 40,
        },
}
