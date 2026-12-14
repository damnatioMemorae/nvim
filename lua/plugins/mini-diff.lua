return {
        "nvim-mini/mini.diff",
        version = false,
        event   = "BufReadPost",
        init    = function()
                vim.o.signcolumn = "yes:1"
                hlq "MiniDiff"
                { "OverAdd", "DiffAdd" }
                    { "OverChange", "DiffChange" }
                    { "OverDelete", "DiffDelete" }
                    { "OverContext", "DiffText" }
                    { "OverChangeBuf", "DiagnosticVirtualTextWarn" }
                    { "OverContextBuf", "DiagnosticVirtualTextWarn" }
                    { "SignAdd", "Changed" }
                    { "SignChange", "Changed" }
                    { "SignDelete", "Removed" }
        end,
        keys    = { { "<leader>g", function() require "mini.diff".toggle_overlay () end } },
        opts    = {
                delay   = { text_change = 0 },
                view    = {
                        priority = 2000,
                        style    = "sign",
                        signs    = {
                                add    = "▌",
                                change = "🮌",
                                delete = "🭻",
                        },
                },
                options = { algorithm = "myers", indent_heuristics = true },
        },
}
