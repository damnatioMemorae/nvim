return {
        "nvim-mini/mini.move",
        init    = function()
                local function move(mode) return function(_) return require "mini.move"["move_"..mode] (_) end end
                local l = T (move "line")
                local s = T (move "selection")
                kmq { "<CR>", "<Nop>", mode = { "n", "x" } }
                submap { "n", "x" } "<C-m>" "USER: move" {
                        { "<C-k>", l "up" },
                        { "<C-j>", l "down" },
                        { "<C-h>", l "left" },
                        { "<C-l>", l "right" },
                        { "<C-k>", s "up",    mode = "x" },
                        { "<C-j>", s "down",  mode = "x" },
                        { "<C-h>", s "left",  mode = "x" },
                        { "<C-l>", s "right", mode = "x" } }
        end,
        version = false,
}
