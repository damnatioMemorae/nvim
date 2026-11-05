local T = require "utils.luq".Applicators.thunk

local fn  = vim.fn
local hl  = vim.hl
local ui  = vim.ui
local api = vim.api
local cmd = vim.cmd
local xo  = { "x", "o" }

local function to(_)
        return function(...)
                local args = { ... }
                return require "various-textobjs"[_] (unpack (args))
        end
end

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
return {
        "chrisgrieser/nvim-various-textobjs",
        event = "BufReadPost",
        keys  = {
                { "<Space>",  T (to "subword") "inner",                mode = "o", desc = "inner subword" },
                { "i<Space>", T (to "subword") "outer",                mode = xo,  desc = "outer subword" },
                { "a<Space>", T (to "subword") "outer",                mode = xo,  desc = "outer subword" },
                -- { "v",        T(to) "value" "inner",                  mode = "o", desc = "inner value" },
                { "iv",       T (to "value") "inner",                  mode = xo,  desc = "inner value" },
                { "av",       T (to "value") "outer",                  mode = xo,  desc = "outer value" },
                { "ik",       T (to "key") "inner",                    mode = xo,  desc = "inner key" },
                { "ak",       T (to "key") "outer",                    mode = xo,  desc = "outer key" },
                { "n",        T (to "nearEoL") "",                     mode = xo,  desc = "near EoL" },
                { "iQ",       T (to "doubleSquareBrackets") "inner",   mode = xo,  desc = "inner doubleSquareBrackets" },
                { "aQ",       T (to "doubleSquareBrackets") "outer",   mode = xo,  desc = "outer doubleSquareBrackets" },
                { "rp",       T (to "restOfParagraph") "",             mode = xo,  desc = "rest of paragraph" },
                { "ri",       T (to "restOfIndentation") "",           mode = xo,  desc = "rest of indentation" },
                { "rg",       "G",                                     mode = "o", desc = "rest of buffer" },
                { "L",        T (to "url") "",                         mode = "o", desc = "URL" },
                { "#",        T (to "cssColor") "outer",               mode = xo,  desc = "outer color" },
                { ".",        T (to "emoji") "",                       mode = xo,  desc = "outer color" },
                { "ii",       T (to "indentation") ("inner", "inner"), mode = xo,  desc = "inner indent" },
                { "ai",       T (to "indentation") ("outer", "outer"), mode = xo,  desc = "outer indent" },
                { "aj",       T (to "indentation") ("outer", "inner"), mode = xo,  desc = "top-border indent" },
                { "iI",       T (to "greedyOuterIndentation") "inner", mode = xo,  desc = "inner greedy indent" },
                { "aI",       T (to "greedyOuterIndentation") "outer", mode = xo,  desc = "outer greedy indent" },
                { "i.",       T (to "chainMember") "inner",            mode = xo,  desc = "inner chainMember" },
                { "a.",       T (to "chainMember") "outer",            mode = xo,  desc = "outer chainMember" },
                { "iy",       T (to "pyTripleQuotes") "inner",         mode = xo,  desc = "inner tripleQuotes",        ft = "python" },
                { "ay",       T (to "pyTripleQuotes") "outer",         mode = xo,  desc = "outer tripleQuotes",        ft = "python" },
                { "iE",       T (to "mdFencedCodeBlock") "inner",      mode = xo,  desc = "inner CodeBlock",           ft = "markdown" },
                { "aE",       T (to "mdFencedCodeBlock") "outer",      mode = xo,  desc = "outer CodeBlock",           ft = "markdown" },
                { "il",       T (to "mdlink") "inner",                 mode = xo,  desc = "inner md-link",             ft = "markdown" },
                { "al",       T (to "mdlink") "outer",                 mode = xo,  desc = "outer md-link",             ft = "markdown" },
                { "is",       T (to "cssSelector") "inner",            mode = xo,  desc = "inner selector",            ft = "css" },
                { "as",       T (to "cssSelector") "outer",            mode = xo,  desc = "outer selector",            ft = "css" },
                { "i|",       T (to "shellPipe") "inner",              mode = "o", desc = "inner pipe",                ft = "sh" },
                { "a|",       T (to "shellPipe") "outer",              mode = "o", desc = "outer pipe",                ft = "sh" },
                { -- DELETE SURROUNDING INDENTATION
                        "dsi",
                        function()
                                to "indentation" ("outer", "outer")
                                if not fn.mode () == "V" then return end
                                cmd.normal { "<", bang = true }
                                local start_border_ln = api.nvim_buf_get_mark (0, "<")[1]
                                local end_border_ln   = api.nvim_buf_get_mark (0, ">")[1]
                                local before          = api.nvim_win_get_cursor (0)
                                cmd (end_border_ln.." delete")
                                cmd (start_border_ln.." delete")
                                vim.defer_fn (function() api.nvim_win_set_cursor (0, before) end, 1)
                        end,
                        desc = "Delete surrounding indent",
                },
                { -- YANK SURROUNDING INNER INDENTATION
                        "ysii",
                        function()
                                local start_pos = api.nvim_win_get_cursor (0)
                                to "indentation" ("outer", "outer")
                                if not fn.mode () == "V" then return end
                                cmd.normal { "V", bang = true }
                                api.nvim_win_set_cursor (0, start_pos)
                                local start_ln   = api.nvim_buf_get_mark (0, "<")[1] - 1
                                local end_ln     = api.nvim_buf_get_mark (0, ">")[1] - 1
                                local dur        = { timeout = 500 }
                                local bufnr      = api.nvim_get_current_buf ()
                                local ns         = api.nvim_create_namespace "ysii"
                                local start_n    = api.nvim_buf_get_mark (0, "<")[1] - 1
                                local end_n      = api.nvim_buf_get_mark (0, ">")[1] - 1
                                local start_line = api.nvim_buf_get_lines (0, start_ln, start_ln + 1, false)[1]
                                local end_line   = api.nvim_buf_get_lines (0, end_ln, end_ln + 1, false)[1]
                                fn.setreg ("+", start_line.."\n"..end_line.."\n")
                                hl.range (bufnr, ns, "CurSearch", { start_n, 0 }, { start_n, -1 }, dur)
                                hl.range (bufnr, ns, "CurSearch", { end_n, 0 },   { end_n, -1 },   dur)
                        end,
                        desc = "Delete surrounding indent",
                },
                { -- OPEN URL (FORWARD SEEKING)
                        "<LocalLeader>x",
                        function()
                                to "url" ""
                                if not fn.mode ():find "v" then
                                        return cmd.normal "gx"
                                end
                                cmd.normal { '"zy', bang = true }
                                local url = fn.getreg "z"
                                ui.open (url)
                        end,
                        desc = "Smart URL Opener",
                },
        },
        opts  = {
                textobjs = {
                        indentation = { blanksAreDelimiter = false },
                        subword     = { noCamelToPascalCase = true },
                        diagnostic  = { wrap = true },
                        url         = { patterns = { [[%l%l%l+://[^%s)%]}"'`>]+]] } },
                },
        },
}
