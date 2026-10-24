local g         = vim.g
local o         = vim.o
local v         = vim.v
local fn        = vim.fn
local ui        = vim.ui
local wo        = vim.wo
local api       = vim.api
local cmd       = vim.cmd
local iter      = vim.iter
local opt_local = vim.opt_local
local levels    = vim.log.levels

g.fold_mode = "rec"

local T = require "utils.luq".Applicators.thunk

hlDyn "FoldText" "LspInlayHint"

---- TEXT ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

o.foldtext = function()
        local start   = fn.getline (v.foldstart)
        local indent  = start:match "^%s*" or ""
        local first   = start
            :gsub ("^%s*", "")
            :gsub ("\t", string.rep (" ", o.tabstop))
        local content = { first.." ... ", "FoldText" }
        return case (indent) {
                [""] = { { indent }, content },
                _    = { { indent }, content },
        }
end

---- INLINE FOLD ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------

local folds    = {}
local prev_pos = {}

local function lineLen(row)
        return #api.nvim_buf_get_lines (0, row, row + 1, true)[1]
end

local function fold(first, last, startCol, endCol, label)
        local ns          = api.nvim_create_namespace ""
        local tail_hidden = first == last or endCol >= lineLen (last)
        api.nvim_buf_set_extmark (0, ns, first, startCol, {
                end_col       = first == last and endCol or lineLen (first),
                conceal       = "",
                virt_text     = { { " "..label.." ", "FoldText" } },
                virt_text_pos = "inline",
                invalidate    = true,
        })
        local hidden_last = tail_hidden and last or last - 1
        if hidden_last > first then
                api.nvim_buf_set_extmark (0, ns, first + 1, 0, {
                        end_row       = hidden_last,
                        conceal_lines = "",
                        invalidate    = true,
                })
        end
        if not tail_hidden then
                api.nvim_buf_set_extmark (0, ns, last, 0, { end_col = endCol, conceal = "", invalidate = true })
        end
        folds[ns] = true
        api.nvim_win_set_cursor (0, { first + 1, startCol })
        prev_pos[api.nvim_get_current_win ()] = { first, startCol }
        opt_local.conceallevel                = math.max (wo.conceallevel, 2)
        opt_local.concealcursor               = "nvic"
end

local function foldAtCursor()
        local row, col = unpack (api.nvim_win_get_cursor (0))
        local ranges   = { { { row - 1, col }, { row - 1, col } }, { { row - 1, 0 }, { row - 1, -1 } } }
        for _, range in ipairs (ranges) do
                local marks = api.nvim_buf_get_extmarks (0, -1, range[1], range[2], { overlap = true, details = true })
                for _, mark in ipairs (marks) do
                        if folds[mark[4].ns_id] then
                                return mark[4].ns_id
                        end
                end
        end
end

local function foldSelection()
        local mode = fn.mode ()
        if mode == "\22" then return vim.notify ("Blockwise selection can't be folded inline", levels.WARN) end
        local region      = fn.getregionpos (fn.getpos "v", fn.getpos ".", { type = mode })
        local head, tail  = region[1][1], region[#region][2]
        local first, last = head[2] - 1, tail[2] - 1
        local start_col   = mode == "V" and #fn.getline (first + 1):match "^%s*" or head[3] - 1
        local end_col     = math.min (tail[3], lineLen (last))
        api.nvim_feedkeys (vim.keycode "<esc>", "nx", false)
        ui.input ({ prompt = "Fold label: " }, function(label)
                if label ~= nil then
                        fold (first, last, start_col, end_col, label ~= "" and label or "…")
                end
        end)
end

local function snap(row, col, prev)
        local marks    = api.nvim_buf_get_extmarks (0, -1, { row, 0 }, { row, -1 }, { overlap = true, details = true })
        local backward = prev and (prev[1] > row or prev[1] == row and prev[2] > col)
        local same_row = prev and prev[1] == row
        for _, mark in ipairs (marks) do
                local ns, start_col, details = mark[4].ns_id, mark[3], mark[4]
                if folds[ns] then
                        local head = api.nvim_buf_get_extmark_by_id (0, ns, 1, {})
                        if details.conceal_lines then
                                local below = details.end_row + 1
                                if backward or below >= api.nvim_buf_line_count (0) then return head[1], head[2] end
                                return below, 0
                        elseif details.virt_text then
                                if col > start_col and col < details.end_col then
                                        if same_row and not backward and details.end_col < lineLen (row) then
                                                return row, details.end_col
                                        end
                                        return row, start_col
                                end
                        elseif col < details.end_col then
                                if same_row and backward then return head[1], head[2] end
                                return row, details.end_col
                        end
                end
        end
end

local function keepCursorVisible()
        if next (folds) == nil then return end
        local win       = api.nvim_get_current_win ()
        local row, col  = unpack (api.nvim_win_get_cursor (win))
        local pos, prev = { row - 1, col }, prev_pos[win]
        for _ = 1, 3 do
                local next_row, next_col = snap (pos[1], pos[2], prev)
                if not next_row then break end
                pos = { next_row, next_col }
        end
        if pos[1] ~= row - 1 or pos[2] ~= col then
                api.nvim_win_set_cursor (win, { pos[1] + 1, pos[2] })
        end
        prev_pos[win] = pos
end

local function unfoldAtCursor()
        local ns = foldAtCursor ()
        if ns then
                api.nvim_buf_clear_namespace (0, ns, 0, -1)
                folds[ns] = nil
        else
                api.nvim_feedkeys (v.count1.."zF", "n", false)
        end
end

auq "CursorMoved" { callback = keepCursorVisible }

---- NAVIGATION ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------

---@param winid number
---@param f fun(): any
---@return any
local function winCall(winid, f)
        return case (winid) {
                [api.nvim_get_current_win ()] = T (f) (),
                [0]                           = T (f) (),
                _                             = T (api.nvim_win_call) (winid, f),
        }
end

---@param winid number
---@return table
local function saveView(winid)
        return winCall (winid, fn.winsaveview)
end

---@param winid number
---@param lnum number
---@return number
local function foldClosed(winid, lnum)
        return winCall (winid, function() return fn.foldclosed (lnum) end)
end

---@param winid number
---@param view table
local function restView(winid, view)
        winCall (winid, function() fn.winrestview (view) end)
end

---@return number
local function getCurLnum()
        return api.nvim_win_get_cursor (0)[1]
end

local function gotoPrevFold()
        local cnt      = v.count1
        local view     = saveView (0)
        local cur_lnum = getCurLnum ()
        cmd "norm! m`"
        local prev_lnum
        local prev_lnum_list = {}
        while cnt > 0 do
                cmd [[keepj norm! zk]]
                local t_lnum = getCurLnum ()
                cmd [[keepj norm! [z]]
                if t_lnum == getCurLnum () then
                        local fold_start_lnum = foldClosed (0, t_lnum)
                        if fold_start_lnum > 0 then
                                cmd (("keepj norm! %dgg"):format (fold_start_lnum))
                        end
                end
                local next_lnum = getCurLnum ()
                while cur_lnum > next_lnum do
                        t_lnum = next_lnum
                        table.insert (prev_lnum_list, next_lnum)
                        cmd [[keepj norm! zj]]
                        next_lnum = getCurLnum ()
                        if next_lnum == t_lnum then
                                break
                        end
                end
                if #prev_lnum_list == 0 then
                        break
                end
                if #prev_lnum_list < cnt then
                        cnt       = cnt - #prev_lnum_list
                        cur_lnum  = prev_lnum_list[1]
                        prev_lnum = cur_lnum
                        cmd (("keepj norm! %dgg"):format (cur_lnum))
                        prev_lnum_list = {}
                else
                        while cnt > 0 do
                                prev_lnum = table.remove (prev_lnum_list)
                                cnt       = cnt - 1
                        end
                end
        end
        restView (0, view)
        if prev_lnum then
                cmd (("norm! %dgg_"):format (prev_lnum))
        end
end

---- OPERATIONS ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------

local function getMaxFoldLvl()
        return iter (fn.range (1, api.nvim_buf_line_count (0)))
            :enumerate ()
            :map (function(lnum) return fn.foldlevel (lnum) end)
            :fold (0, math.max)
end
local function setFoldLvl(lvl)
        local range = { 0, 9 }
        return function()
                guard {
                        lvl >= range[1], function() wo.foldlevel = lvl end,
                        lvl <= range[1], function() wo.foldlevel = lvl end,
                }
        end
end
local function closeTopLvl()
        cmd.normal { "zR", bang = true }
        cmd "%foldclose"
end
local function openTopLvl()
        cmd.normal { "zM", bang = true }
        cmd "%foldopen"
end
local function oc(a)
        return function(b)
                return function()
                        case (g.fold_mode) {
                                rec = function() cmd ("normal! "..a) end,
                                one = function() cmd ("normal! "..b) end,
                        }
                end
        end
end

---- KEYMAP --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

local mode = { "n", "x" }
submode "n" "<M-z>" "Fold Mode" {
        { "K",       "zm",         desc = "Fold Reduce",    nowait = true, mode = mode },
        { "J",       "zr",         desc = "Fold Increase",  nowait = true, mode = mode },
        { "H",       "zM",         desc = "Fold close all", nowait = true, mode = mode },
        { "L",       "zR",         desc = "Fold open all",  nowait = true, mode = mode },
        { "k",       gotoPrevFold, desc = "Fold prev",      nowait = true },
        { "j",       "zj^",        desc = "Fold next",      nowait = true },
        { "h",       "zC^",        desc = "Fold close",     nowait = true },
        { "l",       "zO^",        desc = "Fold open",      nowait = true },
        { "<Up>",    gotoPrevFold, desc = "Fold prev",      nowait = true },
        { "<Down>",  "zj^",        desc = "Fold next",      nowait = true },
        { "<Left>",  "zc^",        desc = "Fold close",     nowait = true },
        { "<Right>", "zo^",        desc = "Fold open",      nowait = true } }

kmq
{ "<Up>", gotoPrevFold, desc = "Fold prev" }
    { "<Down>", "zj^", desc = "Fold next" }
    { "<Left>", "zc^", desc = "Fold close" }
    { "<Right>", "zo^", desc = "Fold open" }

iter { "1", "2", "3", "4", "5", "6", "7", "8", "9" }
    :each (function(_) keymapq { "<M-".._..">", setFoldLvl (tonumber (_) - 1) } end)
