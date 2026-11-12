local api = vim.api

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

bkmq { "<leader>fp", "<cmd>%! yq --output-format=json --prettyPrint<CR>", desc = "User: Prettify Buffer" }
bkmq { "<leader>fm", "<cmd>%! yq --output-format=json --indent=0<CR>", desc = "User: Minify Buffer" }
bkmq { "o", function()
        local line = api.nvim_get_current_line ()
        if line:find "[^,[]$" then return "A,<cr>" end
        return "o"
end, desc = "User: Auto-add comma on `o`", expr = true }
