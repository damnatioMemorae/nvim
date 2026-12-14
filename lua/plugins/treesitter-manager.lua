local function node(nd)
        if vim.treesitter.get_parser (nil, nil, { error = false }) then
                vim.cmd "normal! o"
                require "vim.treesitter._select"["select_"..nd] (vim.v.count1)
                vim.cmd "normal! o"
        end
end

return {
        "romus204/tree-sitter-manager.nvim",
        event = "BufReadPost",
        init  = function()
                vim.o.foldmethod = "expr"
                vim.o.foldexpr   = vim.treesitter.foldexpr
        end,
        keys  = {
                { "m", T (node) "parent", mode = "x" },
                { "M", T (node) "child",  mode = "x" },
        },
        opts  = {
                parser_dir       = vim.fn.stdpath "data".."/site/".."parser",
                query_dir        = vim.fn.stdpath "data".."/site/".."queries",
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
