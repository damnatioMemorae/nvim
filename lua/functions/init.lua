req
"functions"
    "toggle"
    { "make-diagnostics", "QuickFixCmdPre" }
    { "statuscol", "BufReadPost" }
    { "quickfix", "BufReadPost" }
    { "terminal", "BufReadPost" }
    { "folding", "BufReadPost" }
    { "fuzzy", "CmdlineEnter" }
    { "lightbulb", "LspAttach" }
    { "sessions", "VimEnter" }
    { "ui2", "UiEnter" }
    { "aboba", "UiEnter" }
-- { "submode", "UiEnter" }

require "functions.submode"
