---- UI ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
vim.g.blend    = 0
vim.g.winblend = 0
vim.g.backdrop = 60
vim.g.conceal  = true

vim.o.cmdheight      = 0
vim.o.cmdwinheight   = 1
vim.o.lazyredraw     = true
vim.o.showcmd        = false
vim.o.showcmdloc     = "last"
vim.o.number         = true
vim.o.relativenumber = true
vim.o.pumheight      = 10
vim.o.ruler          = false
vim.o.winborder      = Border.Default.None
vim.o.cursorline     = true
vim.o.conceallevel   = 2
vim.o.hlsearch       = false
vim.o.smoothscroll   = true
vim.o.termguicolors  = true
vim.o.winminwidth    = 5
vim.o.inccommand     = "split"
vim.o.pumblend       = 0
vim.o.shortmess      = "tFTIcCasWoOSl"
vim.o.incsearch      = true
vim.o.scrolloff      = 99
vim.o.showmode       = false
vim.o.sidescrolloff  = 4
vim.o.splitbelow     = true
vim.o.splitright     = true
vim.o.foldmarker     = "[[[,]]]"

vim.opt.fillchars = {
        fold      = " ",
        vert      = " ",
        horiz     = " ",
        eob       = " ",
        foldclose = Icon.Arrows.close,
        foldopen  = Icon.Arrows.open,
        foldsep   = "│",
        foldinner = " ",
        diff      = "╱",
}
vim.opt.listchars = {
        nbsp       = "_",
        precedes   = Icon.Misc.ellipsis,
        extends    = Icon.Misc.ellipsis,
        multispace = " ",
        lead       = " ",
        trail      = " ",
        tab        = "  ",
}
vim.opt.guicursor = {
        "n-v-c-sm:block-Cursor",
        "i-ci:ver25-Cursor",
        "r-cr-o:hor20-Cursor",
        "a:blinkwait500-blinkoff500-blinkon500",
}

---- EDITOR --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
vim.g.projectsDir = vim.env.HOME.."/deeznuts/"
vim.g.localRepos  = vim.fs.normalize "$HOME/deeznuts/"
vim.g.codeLens    = true
vim.g.inlayHints  = true
vim.g.indentLines = true
vim.g.diag        = true

vim.o.autoread       = true
vim.o.makeprg        = ""
vim.o.backup         = false
vim.o.swapfile       = false
vim.o.writebackup    = false
vim.o.clipboard      = "unnamedplus"
vim.o.completeopt    = "fuzzy,menu,menuone,popup,preview"
vim.o.ignorecase     = true
vim.o.nrformats      = "bin,hex,blank,unsigned"
vim.o.smartcase      = true
vim.o.startofline    = false
vim.o.autowriteall   = false
vim.o.autowrite      = false
vim.o.confirm        = true
vim.o.exrc           = false
vim.o.grepformat     = "%f:%l:%c:%m"
vim.o.hidden         = true
vim.o.jumpoptions    = "stack"
vim.o.linebreak      = false
vim.o.list           = true
vim.o.mouse          = "a"
vim.o.mousemoveevent = true
vim.o.shell          = vim.fn.environ ().SHELL
vim.o.termsync       = false
vim.o.timeoutlen     = 500
vim.o.undofile       = true
vim.o.undolevels     = 10000
vim.o.whichwrap      = "<>[]hl"
vim.o.wildmenu       = true
vim.o.wildmode       = "noselect:longest"
vim.o.wildoptions    = "exacttext,fuzzy,pum"
vim.o.wrap           = false
vim.o.wrapmargin     = 120
vim.o.bufhidden      = "wipe"
vim.o.updatetime     = 300
vim.o.redrawtime     = 300
vim.o.selection      = "inclusive"

vim.opt.iskeyword      = vim.opt.iskeyword:append "@,48-57,_,-,192-255"
vim.opt.sessionoptions = { "buffers", "curdir", "folds", "globals", "help", "tabpages", "terminal", "winsize" }

---- SPELL ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
vim.opt.spell        = false
vim.opt.spelllang    = "en_us"
vim.opt.spelloptions = "noplainbuffer"

---- TABSPACE ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
vim.o.autoindent  = true
vim.o.shiftround  = true
vim.o.shiftwidth  = 8
vim.o.tabstop     = 2
vim.o.smartindent = true
vim.o.breakindent = true
vim.o.copyindent  = true
vim.o.expandtab   = true
vim.o.textwidth   = 120
