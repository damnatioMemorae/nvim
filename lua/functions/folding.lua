vim.g.fold_mode = "rec"
hlDyn "FoldText" "LspInlayHint"

---- TEXT ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
vim.o.foldtext = function()
        local start   = vim.fn.getline (vim.v.foldstart)
        local indent  = start:match "^%s*" or ""
        local first   = start
            :gsub ("^%s*", "")
            :gsub ("\t", string.rep (" ", vim.o.tabstop))
        local content = { first.." ... ", "FoldText" }
        return case (indent) {
                [""] = { { indent }, content },
                _    = { { indent }, content } }
end

---- NAVIGATION ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------
local function winCall(winid, f)
        return case (winid) {
                [vim.api.nvim_get_current_win ()] = T (f) (),
                [0]                               = T (f) (),
                _                                 = T (vim.api.nvim_win_call) (winid, f) }
end
local function saveView(winid)
        return winCall (winid, vim.fn.winsaveview)
end
local function foldClosed(winid, lnum)
        return winCall (winid, T (vim.fn.foldclosed) (lnum))
end
local function restView(winid, view)
        return winCall (winid, T (vim.fn.winrestview) (view))
end
local function getCurLnum()
        return vim.api.nvim_win_get_cursor (0)[1]
end
local function prev()
        local cnt      = vim.v.count1
        local view     = saveView (0)
        local cur_lnum = getCurLnum ()
        vim.cmd "norm! m`"
        local prev_lnum
        local prev_lnum_list = {}
        while cnt > 0 do
                vim.cmd [[keepj norm! zk]]
                local t_lnum = getCurLnum ()
                vim.cmd [[keepj norm! [z]]
                if t_lnum == getCurLnum () then
                        local fold_start_lnum = foldClosed (0, t_lnum)
                        if fold_start_lnum > 0 then
                                vim.cmd (("keepj norm! %dgg"):format (fold_start_lnum))
                        end
                end
                local next_lnum = getCurLnum ()
                while cur_lnum > next_lnum do
                        t_lnum = next_lnum
                        table.insert (prev_lnum_list, next_lnum)
                        vim.cmd [[keepj norm! zj]]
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
                        vim.cmd (("keepj norm! %dgg"):format (cur_lnum))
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
                vim.cmd (("norm! %dgg_"):format (prev_lnum))
        end
end

---- OPERATIONS ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------
local function setFoldLvl(lvl)
        vim.wo.foldlevel = (lvl >= 0 and lvl <= 9) and lvl
end
local function wrapper(act)
        return function()
                local mtd        = vim.o.foldmethod
                vim.o.foldmethod = mtd
                return type (act) == "function" and act () or (type (act) == "string" and vim.cmd ("normal! "..act))
        end
end

---- KEYMAP --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
foreach (rangeWith (tostring) (1, 9)) (function(_)
        keymapq { "<M-".._..">", T (setFoldLvl) (tonumber (_) - 1) }
end)

submap "n" "<C-l>" "USER: fold" {
        { "k",         prev,  desc = "Fold prev",      nowait = true },
        { "j",         "zj^", desc = "Fold next",      nowait = true },
        { "h",         "zC^", desc = "Fold close",     nowait = true },
        { "l",         "zO^", desc = "Fold open",      nowait = true },
        { "<C-Up>",    prev,  desc = "Fold prev",      nowait = true },
        { "<C-Down>",  "zj^", desc = "Fold next",      nowait = true },
        { "<C-Left>",  "zc^", desc = "Fold close",     nowait = true },
        { "<C-Right>", "zo^", desc = "Fold open",      nowait = true },
        { "<C-K>",     "zm",  desc = "Fold Reduce",    nowait = true, mode = { "n", "x" } },
        { "<C-J>",     "zr",  desc = "Fold Increase",  nowait = true, mode = { "n", "x" } },
        { "<C-H>",     "zM",  desc = "Fold close all", nowait = true, mode = { "n", "x" } },
        { "<C-L>",     "zR",  desc = "Fold open all",  nowait = true, mode = { "n", "x" } } }

kmq
{ "<Up>", wrapper (prev), desc = "USER: Fold prev", mode = { "n", "x" } }
    { "<Down>", wrapper "zj^", desc = "USER: Fold next", mode = { "n", "x" } }
    { "<Left>", wrapper "zc^", desc = "USER: Fold close", mode = { "n", "x" } }
    { "<Right>", wrapper "zo^", desc = "USER: Fold open", mode = { "n", "x" } }
