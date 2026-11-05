local bo  = vim.bo
local api = vim.api

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

bo.commentstring = "/* %s */"

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

bkmq { "!", function()
        local line = api.nvim_get_current_line ()
        local ok   = line:find "!important"
        api.nvim_set_current_line (guard {
                { ok, line:gsub (" ?!important", "") },
                line:gsub (";?$", " !important;", 1) })
end, mode = "n", desc = "Toggle !important" }
