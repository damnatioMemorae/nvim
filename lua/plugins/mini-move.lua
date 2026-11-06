local T = require "utils.luq".Applicators.thunk

local function move(mode)
        return function(direction)
                return require "mini.move"["move_"..mode] (direction)
        end
end

local l = T (move "line")
local s = T (move "selection")
kmq { "<CR>", "<Nop>" }
submode { "n", "x" } "<C-m>" "move" {
        { { "<C-k>", "<up>" },    l "up" },
        { { "<C-j>", "<down>" },  l "down" },
        { { "<C-h>", "<left>" },  l "left" },
        { { "<C-l>", "<right>" }, l "right" },
        { { "<C-k>", "<up>" },    s "up",    mode = "x" },
        { { "<C-j>", "<down>" },  s "down",  mode = "x" },
        { { "<C-h>", "<left>" },  s "left",  mode = "x" },
        { { "<C-l>", "<right>" }, s "right", mode = "x" } }

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
return { "nvim-mini/mini.move", version = false }
