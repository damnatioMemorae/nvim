vim.diagnostic.enable (false, { bufnr = 0 })
vim.opt_local.wrap          = true
vim.opt_local.colorcolumn   = ""
vim.opt_local.statuscolumn  = ""
vim.opt_local.concealcursor = "n"

if vim.fn.expand "%:e" then bkmq { "<LocalLeader>s", "gO", remap = true } end

vim.cmd "wincmd L"

bkmq { "q", vim.cmd.bwipeout, desc = "USER: Quit", nowait = true }
bkmq { "<M-w>", vim.cmd.bwipeout, desc = "USER: Quit" }
