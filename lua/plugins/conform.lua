local format = function() require "conform".format { async = true, timeout_ms = 1000 } end

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
return {
        "stevearc/conform.nvim",
        cmd  = "ConnformInfo",
        keys = { { "=", format, mode = { "n", "x" }, desc = "Format buffer" } },
        opts = {
                log_level           = vim.log.levels.INFO,
                default_format_opts = { lsp_format = "fallback" },
                -- format_on_save      = { lsp_format = "fallback" },
                -- format_after_save   = { lsp_format = "fallback" },
                formatters_by_ft    = {
                        c          = { "clang_format" },
                        cpp        = { "clang_format" },
                        gdscript   = { "gdscript-formatter" },
                        cs         = { "clang_format" },
                        css        = { "prettier" },
                        -- elixir     = { "mix" },
                        go         = { "gofmt", "goimports" },
                        -- haskell    = { "floskell" },
                        -- haskell    = { "fourmolu" },
                        -- haskell    = { "stylish-haskell" },
                        -- haskell    = { lsp_format = "prefer" },
                        html       = { "prettierd", "prettier" },
                        java       = { "google-java-format" },
                        javascript = { "prettierd", "prettier" },
                        jsonc      = { "prettierd", "prettier" },
                        json       = { "prettierd", "prettier" },
                        yaml       = { "prettierd", "prettier" },
                        python     = { "ruff", "isort", "black" },
                        sh         = { "shfmt" },
                        xml        = { "xmlformatter" },
                        zsh        = { "shfmt" },
                        odin       = { "odinfmt" },
                        lua        = { lsp_format = "prefer" },
                        _          = { "trim_whitespace", "trim_newlines", "squeeze_blanks" },
                },
                formatters          = {
                        -- mix                = { args = { "format" } },
                        floskell           = { args = { "--config ~/.config/floskell/config.json" } },
                        clang_format       = { args = { "--style=file" } },
                        shfmt              = { args = { "-ln=bash", "-i=8", "-ci" } },
                        shellcheck         = { args = { "'$FILENAME' --format=diff --shell=bash | patch -p1 '$FILENAME'" } },
                        odinfmt            = { args = { "-stdin" }, stdin = true },
                        ["lua-assignment"] = function(_self, _ctx, _lines, _callback) end,
                        ["shell-home"]     = {
                                format = function(_self, _ctx, lines, callback)
                                        local updated = vim.tbl_map (
                                                function(line)
                                                        return line
                                                            :gsub ("/Users/%a+", "$HOME")
                                                            :gsub ("([^/\\])~/", "%1$HOME/")
                                                end, lines)
                                        callback (nil, updated)
                                end,
                        },
                },
        },
}
