local o     = vim.o
local g     = vim.g
local fn    = vim.fn
local api   = vim.api
local cmd   = vim.cmd
local iter  = vim.iter
local opt_l = vim.opt_local

local T = require "utils.luq".Applicators.thunk

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

opt_l.statuscolumn   = ""
opt_l.signcolumn     = "no"
opt_l.number         = false
opt_l.buflisted      = false
opt_l.relativenumber = false

local height = function(perc) return math.floor (o.lines * perc * 0.01) end
cmd ("resize "..height (30))

local toggle = function(m) g.quickfix_mode = m end
iter (api.nvim_list_wins ()):each (function(win)
        local info = fn.getwininfo (win)[1]
        case (1) {
                [info.quickfix] = T (toggle) "c",
                [info.loclist]  = T (toggle) "l",
        }
end)
