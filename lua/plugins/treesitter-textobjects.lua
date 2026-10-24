local bo     = vim.bo
local api    = vim.api
local cmd    = vim.cmd
local ts     = vim.treesitter
local levels = vim.log.levels

local nxo = { "n", "x", "o" }

---- HELPERS -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

local function addDocstring()
        require "nvim-treesitter-textobjects.move".goto_previous_start ("@function.outer", "textobjects")
        case (bo.filetype) {
                lua = function()
                        local line       = api.nvim_win_get_cursor (0)[1]
                        local indent     = api.nvim_get_current_line ():match "^%s*"
                        local param_line = api.nvim_get_current_line ():match "function.*%((.*)%)$"
                        if param_line == nil then return end
                        local params       = vim.split (param_line, ", ?")
                        local luadoc_lines = vim
                            .iter (params)
                            :map (function(param)
                                    return ("%s---@param %s "):format (indent, param)
                            end)
                            :totable ()
                        api.nvim_buf_set_lines (0, line - 1, line - 1, false, luadoc_lines)
                        api.nvim_win_set_cursor (0, { line, #luadoc_lines[1] })
                        cmd.normal { '"_ciw', bang = true }
                        cmd.startinsert { bang = true }
                end,
                _   = function()
                        vim.notify (bo.filetype.." is not supported.", levels.WARN, { title = "docstring" })
                end,
        }
end

local function swap(obj)
        return function(pos)
                return function(dir)
                        return function()
                                local f = require ("nvim-treesitter-textobjects.".."swap")["swap_"..dir]
                                pcall (f, "@"..obj.."."..pos)
                        end
                end
        end
end

local function jump(obj)
        return function(pos)
                return function(dir)
                        return function()
                                local f = require ("nvim-treesitter-textobjects.".."move")["goto_"..dir.."_start"]
                                pcall (f, "@"..obj.."."..pos, "textobjects")
                                cmd "norm zv"
                        end
                end
        end
end

local function sel(obj)
        return function(pos)
                return function()
                        local f = require ("nvim-treesitter-textobjects.".."select").select_textobject
                        pcall (f, "@"..obj.."."..pos, "textobjects")
                end
        end
end

---- SAME ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

local function getCapture()
        local bufnr = api.nvim_get_current_buf ()
        local lang  = ts.language.get_lang (vim.bo[bufnr].filetype)
        if not lang then return end
        local query = ts.query.get (lang, "textobjects")
        if not query then return end
        local parser   = ts.get_parser (bufnr, lang)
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

local function gotoSame(dir)
        return function()
                local capture = getCapture ()
                if capture then
                        require "nvim-treesitter-textobjects.move"
                            ["goto_"..dir.."_start"] ("@"..capture, "textobjects")
                end
        end
end

local function swapSame(dir)
        return function()
                local capture = getCapture ()
                if capture then
                        require "nvim-treesitter-textobjects.swap"
                            ["swap_"..dir] ("@"..capture, "textobjects")
                end
        end
end

---- SUBMODES ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

submode (nxo) "<M-f>" "TS Jump" {
        { "<M-q>", jump "comment" "outer" "next",         nowait = true },
        { "<M-Q>", jump "comment" "outer" "previous",     nowait = true },
        { "<M-a>", jump "parameter" "inner" "next",       nowait = true },
        { "<M-A>", jump "parameter" "inner" "previous",   nowait = true },
        { "<M-f>", jump "function" "name" "next",         nowait = true },
        { "<M-F>", jump "function" "name" "previous",     nowait = true },
        { "<M-o>", jump "conditional" "inner" "next",     nowait = true },
        { "<M-O>", jump "conditional" "inner" "previous", nowait = true },
        { "<M-c>", jump "call" "outer" "next",            nowait = true },
        { "<M-C>", jump "call" "outer" "previous",        nowait = true },
        { "<M-s>", jump "assignment" "lhs" "next",        nowait = true },
        { "<M-S>", jump "assignment" "lhs" "previous",    nowait = true },
        { "<M-t>", jump "assignment" "outer" "next",      nowait = true },
        { "<M-T>", jump "assignment" "outer" "previous",  nowait = true } }

submode (nxo) "<M-F>" "TS Swap" {
        { "<M-q>", swap "comment" "outer" "next",         nowait = true },
        { "<M-Q>", swap "comment" "outer" "previous",     nowait = true },
        { "<M-a>", swap "parameter" "inner" "next",       nowait = true },
        { "<M-A>", swap "parameter" "inner" "previous",   nowait = true },
        { "<M-f>", swap "function" "name" "next",         nowait = true },
        { "<M-F>", swap "function" "name" "previous",     nowait = true },
        { "<M-o>", swap "conditional" "inner" "next",     nowait = true },
        { "<M-O>", swap "conditional" "inner" "previous", nowait = true },
        { "<M-c>", swap "call" "outer" "next",            nowait = true },
        { "<M-C>", swap "call" "outer" "previous",        nowait = true },
        { "<M-s>", swap "assignment" "lhs" "next",        nowait = true },
        { "<M-S>", swap "assignment" "lhs" "previous",    nowait = true },
        { "<M-t>", swap "assignment" "outer" "next",      nowait = true },
        { "<M-T>", swap "assignment" "outer" "previous",  nowait = true } }

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
return {
        "nvim-treesitter/nvim-treesitter-textobjects",
        branch = "main",
        event  = "BufReadPost",
        keys   = {
                { "sa",    '<cmd>noau norm via"_dP<CR>', desc = "Substitute in arg",     remap = true },
                { "sA",    '<cmd>noau norm vaa"_dP<CR>', desc = "Substitute around arg", remap = true },
                { "<M-a>", gotoSame "next",              desc = "Goto next sibling node" },
                { "<M-A>", gotoSame "previous",          desc = "Goto prev sibling node" },
                { "<M-s>", swapSame "next",              desc = "Swap next sibling node" },
                { "<M-S>", swapSame "previous",          desc = "Swap prev sibling node" },
                { "qf",    addDocstring,                 desc = "add docstring" },
                { -- CHANGE SINGLE COMMENT
                        "cq",
                        function()
                                -- local select_obj = require("nvim-treesitter-textobjects.select").select_textobject
                                -- select_obj("@comment.inner", "textobjects")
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
                                local select_obj = require "nvim-treesitter-textobjects.select".select_textobject
                                select_obj ("@comment.outer", "textobjects")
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
