local function vis(motion)
        return function()
                vim.cmd "normal! o"
                require "spider".motion (motion)
                vim.cmd "normal! o"
        end
end
local function move(motion)
        return function()
                return require "spider".motion (motion)
        end
end

return {
        "chrisgrieser/nvim-spider",
        keys = {
                { "W",     vis "ge",  mode = "x",          desc = "USER: beginning of subword (sticky)" },
                { "w",     vis "w",   mode = "x",          desc = "USER: end of subword (sticky)" },
                { "e",     vis "e",   mode = "x",          desc = "USER: end of subword (sticky)" },
                { "b",     vis "b",   mode = "x",          desc = "USER: beginning of subword (sticky)" },
                { "<M-W>", move "ge", mode = "x",          desc = "USER: beginning of subword" },
                { "<M-w>", move "w",  mode = "x",          desc = "USER: end of subword" },
                { "<M-e>", move "e",  mode = "x",          desc = "USER: end of subword" },
                { "<M-b>", move "b",  mode = "x",          desc = "USER: beginning of subword" },
                { "W",     move "ge", mode = { "n", "o" }, desc = "USER: beginning of subword" },
                { "w",     move "w",  mode = { "n", "o" }, desc = "USER: end of subword" },
                { "e",     move "e",  mode = { "n", "o" }, desc = "USER: end of subword" },
                { "b",     move "b",  mode = { "n" },      desc = "USER: beginning of subword" },
        },
        opts = {
                skipInsignificantPunctuation = false,
                subwordMovement              = true,
                consistentOperatorPending    = true,
                customPattern                = { "%d+" },
        },
}
