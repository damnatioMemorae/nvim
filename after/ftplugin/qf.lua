vim.opt_local.statuscolumn   = ""
vim.opt_local.signcolumn     = "no"
vim.opt_local.number         = false
vim.opt_local.buflisted      = false
vim.opt_local.relativenumber = false


local mut_mode = function(_) vim.g.quickfix_mode = _ end
foreach (vim.api.nvim_list_wins ()) (function(_)
        local info = vim.fn.getwininfo (_)[1]
        case (1) {
                [info.quickfix] = T (mut_mode) "c",
                [info.loclist]  = T (mut_mode) "l" }
end)

local jump = function(dir)
        pcmd ("l"..dir) ("c"..dir)
        vim.cmd "normal! zv"
        vim.cmd "wincmd p"
end

vim.api.nvim_win_resize (vim.api.nvim_get_current_win (), -1, math.floor (vim.o.lines * 30 * 0.01))

---- KEYMAPS -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
bkmq { "<CR>", "<CR>" }
bkmq { "qq", T (jump) "first", desc = "USER: List 1st", ft = "qf" }
bkmq { "Q", T (jump) "last", desc = "USER: List last", ft = "qf" }
bkmq { "D", pcmd (vim.g.quickfix_mode.."expr []"), desc = "USER: List clear" }
bkmq { "dd", function()
        local items = vim.fn.getqflist ()
        local idx   = vim.fn.line "."
        table.remove (items, idx)
        vim.fn.setqflist (items, "r")
end }
