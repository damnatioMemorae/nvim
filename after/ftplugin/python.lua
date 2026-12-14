vim.bo.expandtab  = true
vim.bo.shiftwidth = 4
vim.bo.tabstop    = 4

vim.opt_local.listchars:append { multispace = " " }
vim.opt_local.formatoptions:append "r"

---- VIRTUAL ENVIRONMENT -------------------------------------------------------------------------------------------------------------------------------------------------------------------
vim.defer_fn (function()
                      local venv = (vim.uv.cwd () or "").."/.venv"
                      if vim.uv.fs_stat (venv) then vim.env.VIRTUAL_ENV = venv end ---@diagnostic disable-line: name-style-check
              end, 1)

---- ABBREVIATIONS -------------------------------------------------------------------------------------------------------------------------------------------------------------------------
abbr "True" "true"
abbr "False" "false"
abbr "strip" "trim"
abbr "def" "function"
local com = abbr "#"
com "//"
com "--"
local non = abbr "None"
non "null"
non "nil"
non "none"

---- KEYMAPS -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
bkmq { "g/", function()
        vim.cmd.normal { '"zyi"vi"', bang = true }

        local flag_in_line = vim.api.nvim_get_current_line ():match "re%.([MIDSUA])"
        local data = {
                regex        = vim.fn.getreg "z",
                flags        = flag_in_line and "g"..flag_in_line:gsub ("D", "S"):lower () or "g",
                substitution = "", -- TODO
                delimiter    = '"',
                flavor       = "python",
                testString   = "",
        }
        require "rip-substitute.open-at-regex101".open (data)
end, desc = "USER: Open in regex101" }
bkmq { "<M-s>", function()
        vim.lsp.buf.code_action { context = { only = { "source.fixAll.ruff" } }, apply = true } ---@diagnostic disable-line: assign-type-mismatch,missing-fields
        vim.defer_fn (vim.lsp.buf.format, 50)
end, desc = "USER: Fixall & Format" }
bkmq { "<leader>ci", function()
        vim.lsp.buf.code_action { filter = function(a) return a.title:find "import" ~= nil end, apply = true }
end, desc = "USER: Import word under cursor" }
