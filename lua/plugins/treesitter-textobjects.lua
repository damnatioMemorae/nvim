local function tst(op)
        local function getCapture()
                local bufnr = vim.api.nvim_get_current_buf ()
                local lang  = vim.treesitter.language.get_lang (vim.bo[bufnr].filetype)
                if not lang then return end
                local query = vim.treesitter.query.get (lang, "textobjects")
                if not query then return end
                local parser   = vim.treesitter.get_parser (bufnr, lang) ---@cast parser vim.treesitter.LanguageTree
                local root     = parser:parse ()[1]:root ()
                local cursor   = vim.api.nvim_win_get_cursor (0)
                local row, col = cursor[1] - 1, cursor[2]
                local best_capture, best_size
                for id, node in query:iter_captures (root, bufnr, 0, -1) do
                        local sr, sc, er, ec = node:range ()
                        local contains_cursor = (sr < row or (sr == row and sc <= col))
                            and (row < er or (row == er and col < ec))
                        if contains_cursor then
                                local size = (er - sr) * 1000000 + ec - sc
                                if not best_size or size < best_size then
                                        best_size    = size
                                        best_capture = query.captures[id]
                                end
                        end
                end
                return best_capture
        end
        return function(dir)
                return function(pos)
                        return function(obj)
                                dir       = dir == "prev" and "previous" or dir
                                obj       = obj and obj.."."..pos or getCapture ()
                                local mtd = case (op) {
                                        move = "goto_"..dir.."_start",
                                        swap = "swap_"..dir }
                                local f   = require ("nvim-treesitter-textobjects."..op)[mtd]
                                pcall (f, "@"..obj, "textobjects")
                                vim.cmd "norm zv"
                        end
                end
        end
end
local function sel(obj)
        return function(pos)
                local f = require "nvim-treesitter-textobjects.select".select_textobject
                pcall (f, "@"..obj.."."..pos, "textobjects")
        end
end

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
return {
        "nvim-treesitter/nvim-treesitter-textobjects",
        branch = "main",
        event  = "BufReadPost",
        init   = function()
                local jp  = tst "move" "prev"
                local jn  = tst "move" "next"
                local sp  = tst "swap" "prev"
                local sn  = tst "swap" "next"
                local nxo = { "n", "x", "o" }
                submap (nxo) "<M-f>" "USER: tree-jump" {
                        { "<M-P>", T (jp "outer") "key",         nowait = true },
                        { "<M-p>", T (jn "outer") "key",         nowait = true },
                        { "<M-K>", T (jp "inner") "key",         nowait = true },
                        { "<M-k>", T (jn "inner") "key",         nowait = true },
                        { "<M-Q>", T (jp "outer") "comment",     nowait = true },
                        { "<M-q>", T (jn "outer") "comment",     nowait = true },
                        { "<M-A>", T (jp "inner") "parameter",   nowait = true },
                        { "<M-a>", T (jn "inner") "parameter",   nowait = true },
                        { "<M-F>", T (jp "name") "function",     nowait = true },
                        { "<M-f>", T (jn "name") "function",     nowait = true },
                        { "<M-O>", T (jp "inner") "conditional", nowait = true },
                        { "<M-o>", T (jn "inner") "conditional", nowait = true },
                        { "<M-C>", T (jp "outer") "call",        nowait = true },
                        { "<M-c>", T (jn "outer") "call",        nowait = true },
                        { "<M-S>", T (jp "lhs") "assignment",    nowait = true },
                        { "<M-s>", T (jn "lhs") "assignment",    nowait = true },
                        { "<M-T>", T (jp "outer") "assignment",  nowait = true },
                        { "<M-t>", T (jn "outer") "assignment",  nowait = true } }
                submap (nxo) "<M-F>" "USER: tree-swap" {
                        { "<M-P>", T (sp "outer") "key",         nowait = true },
                        { "<M-p>", T (sn "outer") "key",         nowait = true },
                        { "<M-K>", T (sp "inner") "key",         nowait = true },
                        { "<M-k>", T (sn "inner") "key",         nowait = true },
                        { "<M-Q>", T (sp "outer") "comment",     nowait = true },
                        { "<M-q>", T (sn "outer") "comment",     nowait = true },
                        { "<M-A>", T (sp "inner") "parameter",   nowait = true },
                        { "<M-a>", T (sn "inner") "parameter",   nowait = true },
                        { "<M-F>", T (sp "name") "function",     nowait = true },
                        { "<M-f>", T (sn "name") "function",     nowait = true },
                        { "<M-O>", T (sp "inner") "conditional", nowait = true },
                        { "<M-o>", T (sn "inner") "conditional", nowait = true },
                        { "<M-C>", T (sp "outer") "call",        nowait = true },
                        { "<M-c>", T (sn "outer") "call",        nowait = true },
                        { "<M-S>", T (sp "lhs") "assignment",    nowait = true },
                        { "<M-s>", T (sn "lhs") "assignment",    nowait = true },
                        { "<M-T>", T (sp "outer") "assignment",  nowait = true },
                        { "<M-t>", T (sn "outer") "assignment",  nowait = true } }
        end,
        keys   = {
                { "sa",    '<cmd>noau norm via"_dP<CR>', desc = "Substitute in arg",     remap = true },
                { "sA",    '<cmd>noau norm vaa"_dP<CR>', desc = "Substitute around arg", remap = true },
                { "<M-a>", tst "move" "next" "",         desc = "Goto next sibling node" },
                { "<M-A>", tst "move" "prev" "",         desc = "Goto prev sibling node" },
                { "<M-s>", tst "swap" "next" "",         desc = "Swap next sibling node" },
                { "<M-S>", tst "swap" "prev" "",         desc = "Swap prev sibling node" },
                { -- ADD DOCSTRING
                        "qf",
                        function()
                                tst "move" "prev" "outer" "function"
                                case (vim.bo.filetype) {
                                        lua = function()
                                                local line       = vim.api.nvim_win_get_cursor (0)[1]
                                                local indent     = vim.api.nvim_get_current_line ():match "^%s*"
                                                local param_line = vim.api.nvim_get_current_line ():match "function.*%((.*)%)$"
                                                if param_line == nil then return end
                                                local params       = vim.split (param_line, ", ?")
                                                local luadoc_lines = map (params) (function(_)
                                                        return ("%s---@param %s "):format (indent, _)
                                                end)
                                                vim.api.nvim_buf_set_lines (0, line - 1, line - 1, false, luadoc_lines)
                                                vim.api.nvim_win_set_cursor (0, { line, #luadoc_lines[1] })
                                                vim.cmd.normal { '"_ciw', bang = true }
                                                vim.cmd.startinsert { bang = true }
                                        end,
                                        _   = T (vim.notify) (vim.bo.filetype.." is not supported.", vim.log.levels.WARN, { title = "docstring" }) }
                        end,
                        desc = "add docstring",
                },
                { -- CHANGE SINGLE COMMENT
                        "cq",
                        function()
                                sel "comment" "inner"
                                local com_str = vim.bo.commentstring:format ""
                                vim.cmd.normal { "c"..com_str, bang = true }
                                vim.cmd.startinsert { bang = true }
                        end,
                        desc = "Change single comment",
                },
                { -- STICKY DELETE COMMENT
                        "dq",
                        function()
                                local cursor_before = vim.api.nvim_win_get_cursor (0)
                                sel "comment" "outer"
                                vim.cmd.normal { "d", bang = true }
                                local trimmed_line = vim.api.nvim_get_current_line ():gsub ("%s+$", "")
                                vim.api.nvim_set_current_line (trimmed_line)
                                vim.api.nvim_win_set_cursor (0, cursor_before)
                        end,
                        desc = "Sticky delete single comment",
                },
        },
        opts   = { move = { set_jumps = true }, select = { lookahead = true, include_surrounding_whitespace = false } },
}
