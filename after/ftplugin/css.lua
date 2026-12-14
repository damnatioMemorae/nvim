vim.bo.commentstring = "/* %s */"

bkmq { "!", function()
        local line = vim.api.nvim_get_current_line ()
        vim.api.nvim_set_current_line (guard {
                { line:find "!important", line:gsub (" ?!important", "") },
                line:gsub (";?$", " !important;", 1) })
end, desc = "USER: Toggle !important" }
