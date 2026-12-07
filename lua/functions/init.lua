require "functions.gauss".setup ()

req "functions"
"toggle"
    { "make-diagnostics", "QuickFixCmdPre" }
-- { "statusline", "BufReadPost" }
    { "statuscol", "BufReadPost" }
    { "quickfix", "BufEnter" }
    { "input", "BufReadPost" }
    { "fuzzy", "CmdlineEnter" }
    { "folding", "BufEnter" }
    { "lightbulb", "LspAttach" }
    { "sessions", "VimEnter" }
    { "selector", "VimEnter" }
    { "ui2", "UiEnter" }
