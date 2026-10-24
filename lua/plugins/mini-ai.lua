return {
        "nvim-mini/mini.ai",
        version = false,
        event   = "BufReadPost",
        config  = function()
                local spec_ts = require "mini.ai".gen_spec.treesitter
                require "mini.ai".setup {
                        custom_textobjects = {
                                b = { "%b()", "^.().*().$" },
                                B = { "%(%(().-()%)%)", "%( %(().-()%) %)" },
                                c = { "%b{}", "^.().*().$" },
                                C = { "%{%{().-()%}%}", "%{ %{().-()%} %}" },
                                r = { "%b[]", "^.().*().$" },
                                R = { "%[%[().-()%]%]" },
                                t = { "%b<>", "^.().*().$" },
                                F = spec_ts { a = "@call.outer", i = "@call.inner" },
                                f = spec_ts { a = "@function.outer", i = "@function.inner" },
                                a = spec_ts { a = "@parameter.outer", i = "@parameter.inner" },
                                E = spec_ts { a = "@codeblock.outer", i = "@codeblock.inner" },
                                o = spec_ts {
                                        a = { "@conditional.outer", "@loop.outer" },
                                        i = { "@conditional.inner", "@loop.inner" },
                                },
                        },
                        n_lines            = 50,
                        search_method      = "cover_or_next",
                        silent             = false,
                        mappings           = {
                                around      = "a",
                                inside      = "i",
                                around_next = "an",
                                inside_next = "in",
                                around_last = "al",
                                inside_last = "il",
                        },
                }
        end,
}
