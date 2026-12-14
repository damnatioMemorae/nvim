return {
        "andymass/vim-matchup",
        event = "BufReadPost",
        init  = function()
                vim.g.matchup_matchparen_enabled             = 1
                vim.g.matchup_matchparen_fallback            = 1
                vim.g.matchup_matchparen_timeout             = 30
                vim.g.matchup_matchparen_insert_timeout      = 30
                vim.g.matchup_matchparen_deferred_show_delay = 300
                vim.g.matchup_matchparen_deferred_hide_delay = 30
                vim.g.matchup_matchparen_deferred            = 1
                vim.g.matchup_matchparen_hi_surround_always  = 1
                vim.g.matchup_motion_override_Npercent       = 1 ---@diagnostic disable-line: name-style-check
                vim.g.matchup_text_obj_linewise_operators    = { "d", "y", "c" }
        end,
        keys  = {
                { "(",     "[%",   mode = { "n", "x", "o" }, remap = true },
                { ")",     "]%",   mode = { "n", "x", "o" }, remap = true },
                { "<M-g>", "z%zv", mode = { "n", "x", "o" }, remap = true },
        },
        opts  = { treesitter = { stopline = 100 } },
}
