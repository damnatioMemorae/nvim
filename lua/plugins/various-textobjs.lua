local function to(_)
        return function(...) return require "various-textobjs"[_] (...) end
end

return {
        "chrisgrieser/nvim-various-textobjs",
        keys = {
                { "<Space>",  T (to "subword") "inner",                mode = "o",          desc = "inner subword" },
                { "i<Space>", T (to "subword") "outer",                mode = { "x", "o" }, desc = "outer subword" },
                { "a<Space>", T (to "subword") "outer",                mode = { "x", "o" }, desc = "outer subword" },
                { "iv",       T (to "value") "inner",                  mode = { "x", "o" }, desc = "inner value" },
                { "av",       T (to "value") "outer",                  mode = { "x", "o" }, desc = "outer value" },
                { "ik",       T (to "key") "inner",                    mode = { "x", "o" }, desc = "inner key" },
                { "ak",       T (to "key") "outer",                    mode = { "x", "o" }, desc = "outer key" },
                { "n",        T (to "nearEoL") "",                     mode = { "x", "o" }, desc = "near EoL" },
                { "iQ",       T (to "doubleSquareBrackets") "inner",   mode = { "x", "o" }, desc = "inner doubleSquareBrackets" },
                { "aQ",       T (to "doubleSquareBrackets") "outer",   mode = { "x", "o" }, desc = "outer doubleSquareBrackets" },
                { "rp",       T (to "restOfParagraph") "",             mode = { "x", "o" }, desc = "rest of paragraph" },
                { "ri",       T (to "restOfIndentation") "",           mode = { "x", "o" }, desc = "rest of indentation" },
                { "rg",       "G",                                     mode = "o",          desc = "rest of buffer" },
                { "L",        T (to "url") "",                         mode = "o",          desc = "URL" },
                { ".",        T (to "emoji") "",                       mode = { "x", "o" }, desc = "outer color" },
                { "ii",       T (to "indentation") ("inner", "inner"), mode = { "x", "o" }, desc = "inner indent" },
                { "ai",       T (to "indentation") ("outer", "outer"), mode = { "x", "o" }, desc = "outer indent" },
                { "aj",       T (to "indentation") ("outer", "inner"), mode = { "x", "o" }, desc = "top-border indent" },
                { "iI",       T (to "greedyOuterIndentation") "inner", mode = { "x", "o" }, desc = "inner greedy indent" },
                { "aI",       T (to "greedyOuterIndentation") "outer", mode = { "x", "o" }, desc = "outer greedy indent" },
                { "i.",       T (to "chainMember") "inner",            mode = { "x", "o" }, desc = "inner chainMember" },
                { "a.",       T (to "chainMember") "outer",            mode = { "x", "o" }, desc = "outer chainMember" },
                { "iy",       T (to "pyTripleQuotes") "inner",         mode = { "x", "o" }, desc = "inner tripleQuotes",        ft = "python" },
                { "ay",       T (to "pyTripleQuotes") "outer",         mode = { "x", "o" }, desc = "outer tripleQuotes",        ft = "python" },
                { "iE",       T (to "mdFencedCodeBlock") "inner",      mode = { "x", "o" }, desc = "inner CodeBlock",           ft = "markdown" },
                { "aE",       T (to "mdFencedCodeBlock") "outer",      mode = { "x", "o" }, desc = "outer CodeBlock",           ft = "markdown" },
                { "il",       T (to "mdlink") "inner",                 mode = { "x", "o" }, desc = "inner md-link",             ft = "markdown" },
                { "al",       T (to "mdlink") "outer",                 mode = { "x", "o" }, desc = "outer md-link",             ft = "markdown" },
                { "is",       T (to "cssSelector") "inner",            mode = { "x", "o" }, desc = "inner selector",            ft = "css" },
                { "as",       T (to "cssSelector") "outer",            mode = { "x", "o" }, desc = "outer selector",            ft = "css" },
                { "#",        T (to "cssColor") "outer",               mode = { "x", "o" }, desc = "outer color",               ft = "css" },
                { "i|",       T (to "shellPipe") "inner",              mode = "o",          desc = "inner pipe",                ft = "sh" },
                { "a|",       T (to "shellPipe") "outer",              mode = "o",          desc = "outer pipe",                ft = "sh" },
                { -- DELETE SURROUNDING INDENTATION
                        "dsi",
                        function()
                                to "indentation" ("outer", "outer")
                                if not vim.fn.mode () == "V" then return end
                                vim.cmd.normal { "<", bang = true }
                                local start_border_ln = vim.api.nvim_buf_get_mark (0, "<")[1]
                                local end_border_ln   = vim.api.nvim_buf_get_mark (0, ">")[1]
                                local before          = vim.api.nvim_win_get_cursor (0)
                                vim.cmd (end_border_ln.." delete")
                                vim.cmd (start_border_ln.." delete")
                                vim.defer_fn (T (vim.api.nvim_win_set_cursor) (0, before), 1)
                        end,
                        desc = "Delete surrounding indent",
                },
                { -- YANK SURROUNDING INNER INDENTATION
                        "ysii",
                        function()
                                local start_pos = vim.api.nvim_win_get_cursor (0)
                                to "indentation" ("outer", "outer")
                                if not vim.fn.mode () == "V" then return end
                                vim.cmd.normal { "V", bang = true }
                                vim.api.nvim_win_set_cursor (0, start_pos)
                                local start_ln   = vim.api.nvim_buf_get_mark (0, "<")[1] - 1
                                local end_ln     = vim.api.nvim_buf_get_mark (0, ">")[1] - 1
                                local dur        = { timeout = 500 }
                                local bufnr      = vim.api.nvim_get_current_buf ()
                                local ns         = vim.api.nvim_create_namespace "ysii"
                                local start_n    = vim.api.nvim_buf_get_mark (0, "<")[1] - 1
                                local end_n      = vim.api.nvim_buf_get_mark (0, ">")[1] - 1
                                local start_line = vim.api.nvim_buf_get_lines (0, start_ln, start_ln + 1, false)[1]
                                local end_line   = vim.api.nvim_buf_get_lines (0, end_ln, end_ln + 1, false)[1]
                                vim.fn.setreg ("+", start_line.."\n"..end_line.."\n")
                                vim.hl.range (bufnr, ns, "CurSearch", { start_n, 0 }, { start_n, -1 }, dur)
                                vim.hl.range (bufnr, ns, "CurSearch", { end_n, 0 },   { end_n, -1 },   dur)
                        end,
                        desc = "Delete surrounding indent",
                },
                { -- OPEN URL (FORWARD SEEKING)
                        "<LocalLeader>x",
                        function()
                                to "url" ""
                                if not vim.fn.mode ():find "v" then return vim.cmd.normal "gx" end
                                vim.cmd.normal { '"zy', bang = true }
                                vim.ui.open (vim.fn.getreg "z")
                        end,
                        desc = "Smart URL Opener",
                },
        },
        opts = {
                textobjs = {
                        indentation = { blanksAreDelimiter = false },
                        subword     = { noCamelToPascalCase = true },
                        diagnostic  = { wrap = true },
                        url         = { patterns = { [[%l%l%l+://[^%s)%]}"'`>]+]] } },
                },
        },
}
