local T = require "utils.luq".applicator.thunk

local opt_l = vim.opt_local

local function md(_)
        return function(__)
                return require "functions.md-tools"[_] (__)
        end
end

---- OPTIONS -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
opt_l.shiftwidth     = 8
opt_l.tabstop        = 8
opt_l.commentstring  = "<!-- %s -->"
opt_l.number         = false
opt_l.relativenumber = false
opt_l.signcolumn     = "no"
opt_l.colorcolumn    = ""
opt_l.statuscolumn   = ""

opt_l.listchars:remove "trail"
opt_l.listchars:append { multispace = "·" }
opt_l.conceallevel  = 2
opt_l.concealcursor = "n"

-- hard-wrap when typing beyond `textwidth`
-- vim.schedule (function() opt_l.formatoptions:append "t" end)
vim.schedule (function() opt_l.formatoptions:append "t" end)

---- ABBREVIATIONS -------------------------------------------------------------------------------------------------------------------------------------------------------------------------
abbr "→" "->"

---- KEYMAPS -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
bkmq { "<leader>cu", md "addTitleToUrl", desc = "User: Add title to URL" }
bkmq { "o", T (md "autoBullet") "o", desc = "User: Auto-bullet o" }
bkmq { "O", T (md "autoBullet") "O", desc = "User: Auto-bullet O" }
bkmq { "<CR>", T (md "autoBullet") "<CR>", desc = "User: Auto-bullet <CR>", mode = "i" }

-- bkmq { "<C-Down>", "]]", desc = "Next heading", remap = true, silent = true }
-- bkmq { "<C-Up>", "[[", desc = "Prev heading", remap = true, silent = true }

-- local nxi = { "n", "x", "i" }
-- bkmq { "<M-t>", T (md "cycle") "list", desc = "Cyclelist types", mode = nxi }
-- bkmq { "<C-a>", T (md "cycle") "task", desc = "Cycle  task states", mode = nxi }
-- bkmq { "<M-u>", T (md "wrap") "link", desc = "Link", mode = nxi }
-- bkmq { "<M-s>", T (md "wrap") "**", desc = "Bold", mode = nxi }
-- bkmq { "<M-i>", T (md "wrap") "_", desc = "Italic", mode = nxi }
-- bkmq { "<M-e>", T (md "wrap") "`", desc = "Inline code", mode = nxi }
