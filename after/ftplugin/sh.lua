abbr "#" "//"
abbr "sleep" "delay"
abbr "local" "const"
abbr "=~" "~="

bkmq { "<M-s>", function()
        vim.cmd [[% substitute_/Users/\w\+/_$HOME/_e]]
        vim.lsp.buf.format ()
end, desc = "USER: Format" }
