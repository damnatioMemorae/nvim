local function move(mode)
        return function(direction) return function() return require "mini.move"["move_"..mode] (direction) end end
end

submode { "n", "x" } "<M-o>" "Move Mode" {
        { "k", move "line" "up" },
        { "j", move "line" "down" },
        { "h", move "line" "left" },
        { "l", move "line" "right" },
        { "k", move "selection" "up",    mode = "x" },
        { "j", move "selection" "down",  mode = "x" },
        { "h", move "selection" "left",  mode = "x" },
        { "l", move "selection" "right", mode = "x" } }

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
return { "nvim-mini/mini.move", version = false }
