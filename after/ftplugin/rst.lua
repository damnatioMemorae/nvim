local opt_l = vim.opt_local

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
