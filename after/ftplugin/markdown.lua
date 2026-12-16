local tools = require "functions.md-tool"
local function md(_)
        return function(...)
                local args = { ... }
                return tools[_] (unpack (args))
        end
end

---- OPTIONS -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
vim.opt_local.shiftwidth     = 2
vim.opt_local.tabstop        = 2
vim.opt_local.commentstring  = "<!-- %s -->"
vim.opt_local.number         = false
vim.opt_local.relativenumber = false
vim.opt_local.signcolumn     = "no"
vim.opt_local.colorcolumn    = ""
vim.opt_local.concealcursor  = "n"
vim.opt_local.statuscolumn   = ""
vim.opt_local.conceallevel   = 2
vim.opt_local.wrap           = true
vim.opt_local.listchars:remove "trail"
vim.opt_local.listchars:append { multispace = "·" }

local pad = 2
if vim.fn.fnamemodify (vim.api.nvim_buf_get_name (0), ":t:r") ~= "README" then
        local col                  = string.rep (" ", math.floor (vim.o.columns) * 0.30)
        -- vim.opt_local.statuscolumn = "                        "
        vim.opt_local.wrap         = true
        vim.opt_local.wrapmargin   = 40
        vim.opt_local.textwidth    = 80
        -- vim.opt_local.linebreak    = true
        vim.opt_local.breakindent  = false
        vim.opt_local.statuscolumn = col
        auq "VimResized" { callback = function()
                if vim.fn.fnamemodify (vim.api.nvim_buf_get_name (0), ":e") == "markdown" then
                        vim.opt_local.statuscolumn = col
                end
        end }
end

-- hard-wrap when typing beyond `textwidth`
-- vim.schedule (function() opt_l.formatoptions:append "t" end)
vim.schedule (function() vim.opt_local.formatoptions:append "t" end)

---- ABBREVIATIONS -------------------------------------------------------------------------------------------------------------------------------------------------------------------------
abbr "→" "->"

---- KEYMAPS -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
bkmq { "<leader>cu", md "addTitleToUrl", desc = "USER: Add title to URL" }
bkmq { "o", T (md "autoBullet") "o", desc = "USER: Auto-bullet o" }
bkmq { "O", T (md "autoBullet") "O", desc = "USER: Auto-bullet O" }
bkmq { "<CR>", T (md "autoBullet") "<CR>", desc = "USER: Auto-bullet <CR>", mode = "i" }

-- bkmq { "<C-Down>", "]]", desc = "Next heading", remap = true, silent = true }
-- bkmq { "<C-Up>", "[[", desc = "Prev heading", remap = true, silent = true }

bkmq { "<C-a>", T (md "cycle") "task", desc = "Cycle  task states", mode = { "n", "x", "i" } }
bkmq { "<M-t>", T (md "cycle") "list", desc = "Cyclelist types", mode = { "n", "x", "i" } }
bkmq { "<M-Tab>", function()
        pad = pad + 1
        vim.opt_local.statuscolumn = string.rep (" ", math.floor (vim.o.columns) * (pad * 0.01))
end, desc = "Increase padding" }
bkmq { "<M-S-Tab>", function()
        pad = pad - 1
        vim.opt_local.statuscolumn = string.rep (" ", math.floor (vim.o.columns) * (pad * 0.01))
end, desc = "Decrease padding" }
bkmq { "<CR>", function()
        local block = tools.eval ()
        if not block then return vim.notify ("Not inside a code block", vim.log.levels.ERROR) end
        local src       = vim.split (block.heading, " ")
        local _language = fst (src)
        local bin       = case (src) {
                [X.lenq (1)] = id,
                _            = tail }
        return vim.system (bin, { stdin = block.code, text = true }, function(res)
                vim.schedule (function()
                        local out = res.stdout or ""
                        local err = res.stderr or ""
                        if res.code ~= 0 then out = out..err end
                        if out ~= "" then tools.insert (block, out) end
                end)
        end)
end, desc = "Eval block" }
-- bkmq { "<M-u>", T (md "wrap") "link", desc = "Link", mode = { "n", "x", "i" } }
-- bkmq { "<M-s>", T (md "wrap") "**", desc = "Bold", mode = { "n", "x", "i" } }
-- bkmq { "<M-i>", T (md "wrap") "_", desc = "Italic", mode = { "n", "x", "i" } }
-- bkmq { "<M-e>", T (md "wrap") "`", desc = "Inline code", mode = { "n", "x", "i" } }
