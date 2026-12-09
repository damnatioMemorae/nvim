local T = require "utils.luq".applicator.thunk

local bo     = vim.bo
local api    = vim.api
local cmd    = vim.cmd
local ts     = vim.treesitter
local levels = vim.log.levels
local iter   = vim.iter

---- HELPERS -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
local function getCapture()
        local bufnr = api.nvim_get_current_buf ()
        local lang  = ts.language.get_lang (vim.bo[bufnr].filetype)
        if not lang then return end
        local query = ts.query.get (lang, "textobjects")
        if not query then return end
        local parser   = ts.get_parser (bufnr, lang) ---@cast parser vim.treesitter.LanguageTree
        local root     = parser:parse ()[1]:root ()
        local cursor   = api.nvim_win_get_cursor (0)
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

local function tst(op)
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
                                cmd "norm zv"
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

local function addDocstring()
        tst "move" "prev" "outer" "function"
        case (bo.filetype) {
                lua = function()
                        local line       = api.nvim_win_get_cursor (0)[1]
                        local indent     = api.nvim_get_current_line ():match "^%s*"
                        local param_line = api.nvim_get_current_line ():match "function.*%((.*)%)$"
                        if param_line == nil then return end
                        local params       = vim.split (param_line, ", ?")
                        local luadoc_lines = iter (params)
                            :map (function(param)
                                    return ("%s---@param %s "):format (indent, param)
                            end)
                            :totable ()
                        api.nvim_buf_set_lines (0, line - 1, line - 1, false, luadoc_lines)
                        api.nvim_win_set_cursor (0, { line, #luadoc_lines[1] })
                        cmd.normal { '"_ciw', bang = true }
                        cmd.startinsert { bang = true }
                end,
                _   = T (vim.notify) (bo.filetype.." is not supported.", levels.WARN, { title = "docstring" }) }
end

---- SUBMAPS -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
local nxo  = { "n", "x", "o" }
local jump = tst "move"
local swap = tst "swap"

local jp = jump "prev"
local jn = jump "next"
submap (nxo) "<M-f>" "tree-jump" {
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

local sp = swap "prev"
local sn = swap "next"
submap (nxo) "<M-F>" "tree-swap" {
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

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
return {
        "nvim-treesitter/nvim-treesitter-textobjects",
        branch = "main",
        -- event  = "BufReadPost",
        keys   = {
                { "sa",    '<cmd>noau norm via"_dP<CR>', desc = "Substitute in arg",     remap = true },
                { "sA",    '<cmd>noau norm vaa"_dP<CR>', desc = "Substitute around arg", remap = true },
                { "<M-a>", jump "next" "",               desc = "Goto next sibling node" },
                { "<M-A>", jump "prev" "",               desc = "Goto prev sibling node" },
                { "<M-s>", swap "next" "",               desc = "Swap next sibling node" },
                { "<M-S>", swap "prev" "",               desc = "Swap prev sibling node" },
                { "qf",    addDocstring,                 desc = "add docstring" },
                { -- CHANGE SINGLE COMMENT
                        "cq",
                        function()
                                sel "comment" "inner"
                                local com_str = bo.commentstring:format ""
                                cmd.normal { "c"..com_str, bang = true }
                                cmd.startinsert { bang = true }
                        end,
                        desc = "Change single comment",
                },
                { -- STICKY DELETE COMMENT
                        "dq",
                        function()
                                local cursor_before = api.nvim_win_get_cursor (0)
                                sel "comment" "outer"
                                cmd.normal { "d", bang = true }
                                local trimmed_line = api.nvim_get_current_line ():gsub ("%s+$", "")
                                api.nvim_set_current_line (trimmed_line)
                                api.nvim_win_set_cursor (0, cursor_before)
                        end,
                        desc = "Sticky delete single comment",
                },
        },
        opts   = { move = { set_jumps = true }, select = { lookahead = true, include_surrounding_whitespace = false } },
}
