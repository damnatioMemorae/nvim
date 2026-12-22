local misc  = require "utils.misc"
local l     = misc.Lines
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
vim.opt_local.conceallevel   = 1
vim.opt_local.wrap           = true
vim.opt_local.listchars:remove "trail"
vim.opt_local.listchars:append { multispace = "·" }

if vim.fn.fnamemodify (vim.api.nvim_buf_get_name (0), ":t:r") ~= "README" then
        -- vim.opt_local.statuscolumn = "                        "
        vim.opt_local.wrap        = true
        vim.opt_local.wrapmargin  = 40
        vim.opt_local.textwidth   = 80
        -- vim.opt_local.linebreak    = true
        vim.opt_local.breakindent = false
end

-- hard-wrap when typing beyond `textwidth`
-- vim.schedule (function() opt_l.formatoptions:append "t" end)
vim.schedule (function() vim.opt_local.formatoptions:append "t" end)
local function runBlock(opts)
        local file  = vim.fn.tempname ()
        local block = tools.getBlock ()
        if not block then return end
        local code = case (vim.fn.mode ()) {
                [{ "v", "V" }] = T (unpack) (misc.visLines ()),
                _              = block.code }
        vim.fn.writefile (vim.split (code, "\n", { plain = true }), file)
        vim.system (tail (append (file) (vim.split (block.heading, " "))), { text = true }, function(res)
                local text = guard {
                        { res.code ~= 0,    T (l.build { "", "- ERROR", "```text" } "```") (res.stdout..(res.stderr or "")) },
                        { res.stdout == "", T (l.build { "", "- OUTPUT", "```text" } "```") "EMPTY" },
                        T (l.build { "", "- SUCCESS", "```text" } "```") (res.stdout) }
                vim.schedule (function()
                        vim.fn.delete (file)
                        case (opts) {
                                insert = T (l.insert { true, vim.api.nvim_get_current_buf () } (block.end_row)) (text),
                                vert   = function()
                                        local buf = vim.api.nvim_create_buf (false, true)
                                        local win = winq (buf) {
                                                width = math.floor (vim.o.columns * 0.50),
                                                style = "minimal",
                                                split = "right" }
                                        l.insert { false, buf } (block.end_row) (text)
                                end,
                        }
                end)
        end)
end

---- KEYMAPS -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
bkmq { "<leader>cu", md "addTitleToUrl", desc = "USER: Add title to URL" }
bkmq { "o", T (md "autoBullet") "o", desc = "USER: Auto-bullet o" }
bkmq { "O", T (md "autoBullet") "O", desc = "USER: Auto-bullet O" }
bkmq { "<CR>", T (md "autoBullet") "<CR>", desc = "USER: Auto-bullet <CR>", mode = "i" }

bkmq { "<C-a>", T (md "cycle") "task", desc = "USER: Cycle  task states", mode = { "n", "x", "i" } }
bkmq { "<M-t>", T (md "cycle") "list", desc = "USER: Cyclelist types", mode = { "n", "x", "i" } }
bkmq { "<CR>", T (runBlock) "vert", desc = "USER: Eval block", mode = { "n", "x" } }
bkmq { "<M-CR>", tools.stitch, desc = "USER: Stitch blocks together" }

-- bkmq { "<M-u>", T (md "wrap") "link", desc = "Link", mode = { "n", "x", "i" } }
-- bkmq { "<M-s>", T (md "wrap") "**", desc = "Bold", mode = { "n", "x", "i" } }
-- bkmq { "<M-i>", T (md "wrap") "_", desc = "Italic", mode = { "n", "x", "i" } }
-- bkmq { "<M-e>", T (md "wrap") "`", desc = "Inline code", mode = { "n", "x", "i" } }
