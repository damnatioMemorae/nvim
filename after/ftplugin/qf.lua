local T = require "utils.luq".applicator.thunk

local o     = vim.o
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

local height = function(perc) return math.floor (o.lines * perc * 0.01) end
cmd ("resize "..height (30))

local toggle = function(_) g.quickfix_mode = _ end
iter (api.nvim_list_wins ()):each (function(win)
        local info = fn.getwininfo (win)[1]
        case (1) {
                [info.quickfix] = T (toggle) "c",
                [info.loclist]  = T (toggle) "l",
        }
end)

local jump = function(dir)
        pcmd ("l"..dir) ("c"..dir)
        cmd "normal! zv"
        cmd "wincmd p"
end

bkmq { "<CR>", "<CR>" }
bkmq { "qq", T (jump) "first", desc = "User: List 1st", ft = "qf" }
bkmq { "Q", T (jump) "last", desc = "User: List last", ft = "qf" }
bkmq { "D", pcmd (g.quickfix_mode.."expr []"), desc = "User: List clear" }
bkmq { "dd", function()
        local items = fn.getqflist ()
        local idx   = fn.line "."
        table.remove (items, idx)
        fn.setqflist (items, "r")
end }
