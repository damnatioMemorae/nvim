local ns = vim.api.nvim_create_namespace "nvim.multicursor"

local M = {}
---- CLEAR ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
function M.clear()
        return vim.api.nvim_buf_clear_namespace (0, ns, 0, -1)
end

---- ALIGN ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
function M.align()
        local buf      = vim.api.nvim_get_current_buf ()
        local ext_curs = vim.api.nvim_buf_get_extmarks (buf, ns, 0, -1)
        if #ext_curs == 0 then return end
        local pcur        = vim.pos.cursor ()
        local nlines      = vim.api.nvim_buf_line_count (buf)
        local curs        = vim.iter (ext_curs)
            :filter (function(_) return _[2] < nlines end)
            :map (function(_) return vim.pos.extmark (buf, _[2], _[3]) end) ---@diagnostic disable-line: missing-return-value
            :totable ()
        curs[#curs + 1]   = pcur
        curs              = vim.iter (curs)
            :unique (function(_) return ("%d:%d"):format (_.row, _.col) end) ---@diagnostic disable-line: undefined-field
            :totable ()
        local grps        = {}
        local max_grp_cnt = 0
        for _, _pos in ipairs (curs) do
                local cols      = grps[_pos.row] or {}
                grps[_pos.row]  = cols
                cols[#cols + 1] = _pos.col
                max_grp_cnt     = math.max (max_grp_cnt, #cols)
        end
        foreach (grps) (table.sort)
        -- for _, cols in pairs (grps) do
        --         table.sort (cols)
        -- end
        local tgt_cols = {}
        for i = 1, max_grp_cnt do
                local max_gap = 0
                for _, cols in pairs (grps) do
                        if cols[i] then max_gap = math.max (max_gap, cols[i] - (cols[i - 1] or 0)) end
                end
                tgt_cols[i] = (tgt_cols[i - 1] or 0) + max_gap
        end
        for row, cols in pairs (grps) do
                for i = #cols, 1, -1 do
                        local prev_tgt = i > 1 and tgt_cols[i - 1] or 0
                        local prev_col = i > 1 and cols[i - 1] or 0
                        local spcs     = (tgt_cols[i] - prev_tgt) - (cols[i] - prev_col)
                        if spcs > 0 then
                                vim.api.nvim_buf_set_text (buf, row, cols[i], row, cols[i], { string.rep (" ", spcs) })
                        end
                end
        end
        vim.iter (grps[pcur.row])
            :enumerate ()
            :filter (function(_) return _ == pcur.col end)
            :each (function(_) vim.api.nvim_win_set_cursor (0, { pcur.row + 1, tgt_cols[_] }) end)
end

---- MATCH ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
local function takePrimary(lnum, col)
        vim.api.nvim_win_set_cursor (0, { lnum, col })
        local a = { lnum - 1, col }
        foreach (vim.api.nvim_buf_get_extmarks (0, ns, a, a, {})) (function(_)
                vim.api.nvim_buf_del_extmark (0, ns, _[1])
        end)
end

local function selectPattern()
        local s, e = vim.fn.getpos "v", vim.fn.getpos "."
        if s[2] > e[2] or (s[2] == e[2] and s[3] > e[3]) then
                s, e = e, s
        end
        local text    = vim.fn.getregion (s, e, { type = vim.fn.mode () })
        local escaped = vim.tbl_map (function(_) return vim.fn.escape (_, [[\]]) end, text)
        vim.fn.setreg ("/", [[\V\C]]..table.concat (escaped, [[\n]]))
        vim.bo.follow = false
        return s, e, vim.fn.getreg "/"
end

function M.nextWord()
        local word = vim.fn.expand "<cword>"
        if word == "" then return end
        vim.bo.follow = false
        local _pos    = vim.fn.searchpos ([[\<]], "bcn", vim.fn.line ".")
        vim.api.nvim_buf_set_extmark (0, ns, _pos[1] - 1, _pos[2] - 1, {})
        vim.fn.setreg ("/", [[\V\C\<]]..vim.fn.escape (word, [[\]])..[[\>]])
        vim.v.searchforward = 1
        vim.cmd "normal! n"
        local r, c = unpack (vim.api.nvim_win_get_cursor (0))
        takePrimary (r, c)
        vim.bo.follow = true
end

function M.everyWord()
        vim.api.nvim_buf_clear_namespace (0, ns, 0, -1)
        foreach (vim.fn.matchbufline ("%", vim.fn.expand "<cword>", 1, "$")) (function(_)
                vim.api.nvim_buf_set_extmark (0, ns, _.lnum - 1, _.byteidx, {})
        end)
        vim.cmd "norm! 1q="
end

function M.nextSel()
        local s, e, pat = selectPattern ()
        vim.api.nvim_win_set_cursor (0, { e[2], e[3] - 1 })
        local m = vim.fn.searchpos (pat, "W")
        if m[1] == 0 then
                vim.cmd "normal! \27gv"
                vim.bo.follow = true
                return
        end
        local me = vim.fn.searchpos (pat, "cenW")
        vim.cmd "normal! \27"
        vim.api.nvim_buf_set_mark (0, "<", s[2],  s[3] - 1,  {})
        vim.api.nvim_buf_set_mark (0, ">", me[1], me[2] - 1, {})
        vim.cmd "normal! gvzqgn"
        takePrimary (m[1], m[2] - 1)
        vim.cmd "normal! gn\27"
        vim.bo.follow = true
        vim.api.nvim_feedkeys ("gv", "n", false)
end

function M.everySel()
        local s = selectPattern ()
        vim.cmd "normal! \27"
        local view = vim.fn.winsaveview ()
        vim.cmd "normal! ggVGzqgn"
        vim.fn.winrestview (view)
        takePrimary (s[2], s[3] - 1)
        vim.cmd "normal! gn\27"
        vim.bo.follow = true
        vim.api.nvim_feedkeys ("gv", "n", false)
end

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
return M
