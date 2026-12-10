local T = require "utils.luq".applicator.thunk

local g     = vim.g
local fn    = vim.fn
local api   = vim.api
local cmd   = vim.cmd
local iter  = vim.iter
local opt_l = vim.opt_local
--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

opt_l.statuscolumn   = ""
opt_l.signcolumn     = "no"
opt_l.number         = false
opt_l.buflisted      = false
opt_l.relativenumber = false


local mut_mode = function(_) g.quickfix_mode = _ end
iter (api.nvim_list_wins ()):each (function(win) ---@param  win integer
        local info = fn.getwininfo (win)[1]
        case (1) {
                [info.quickfix] = T (mut_mode) "c",
                [info.loclist]  = T (mut_mode) "l" }
end)

local jump = function(dir)
        pcmd ("l"..dir) ("c"..dir)
        cmd "normal! zv"
        cmd "wincmd p"
end

api.nvim_win_resize (api.nvim_get_current_win (), -1, math.floor (vim.o.lines * 30 * 0.01))

---- KEYMAPS -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
bkmq { "<CR>", "<CR>" }
bkmq { "qq", T (jump) "first", desc = "USER: List 1st", ft = "qf" }
bkmq { "Q", T (jump) "last", desc = "USER: List last", ft = "qf" }
bkmq { "D", pcmd (g.quickfix_mode.."expr []"), desc = "USER: List clear" }
bkmq { "dd", function()
        local items = fn.getqflist ()
        local idx   = fn.line "."
        table.remove (items, idx)
        fn.setqflist (items, "r")
end }
