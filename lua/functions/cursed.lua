local fn   = vim.fn
local go   = vim.go
local api  = vim.api
local pos  = vim.pos
local iter = vim.iter
local ns   = api.nvim_create_namespace "nvim.multicursor"
---- ALIGN ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

local function align()
        local buf      = api.nvim_get_current_buf ()
        local ext_curs = api.nvim_buf_get_extmarks (buf, ns, 0, -1)
        if #ext_curs == 0 then return end
        local pcur        = pos.cursor ()
        local nlines      = api.nvim_buf_line_count (buf)
        local curs        = iter (ext_curs)
            :filter (function(_) return _[2] < nlines end)
            :map (function(_) return pos.extmark (buf, _[2], _[3]) end) ---@diagnostic disable-line: missing-return-value
            :totable ()
        curs[#curs + 1]   = pcur
        curs              = iter (curs)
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
        for _, cols in pairs (grps) do
                table.sort (cols)
        end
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
                                api.nvim_buf_set_text (buf, row, cols[i], row, cols[i], { string.rep (" ", spcs) })
                        end
                end
        end
        local cols = grps[pcur.row]
        for i, col in ipairs (cols) do
                if col == pcur.col then
                        api.nvim_win_set_cursor (0, { pcur.row + 1, tgt_cols[i] })
                        break
                end
        end
end

---- OPERATOR ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
local function cwordOperator(visual)
        local cword_start, cword_end = fn.getpos "'<", fn.getpos "'>"
        local cword                  = fn.getregion (cword_start, cword_end)[1]
        if not visual and fn.match (cword, [[^\k\+$]]) ~= -1 then
                cword = [[\V\<]]..fn.escape (cword, [[\]])..[[\>]]
        else
                cword = [[\V]]..fn.escape (cword, [[\]])
        end

        -- set the first cursor to the beginning of cword
        -- NOTE: I also set this on `.` since there's no v:operator_pos, see
        -- https://github.com/neovim/neovim/issues/41830
        Custom.cursor_before_operator = { cword_start[2], cword_start[3] - 1 }
        go.operatorfunc               = function(mode)
                local range_start = api.nvim_buf_get_mark (0, "[")
                local range_end   = api.nvim_buf_get_mark (0, "]")
                if mode == "line" then
                        range_start[2] = 0
                        range_end[2]   = #fn.getline (range_end[1])
                end
                local matches = fn.matchbufline ("%", cword, range_start[1], range_end[1])
                for _, match in ipairs (matches) do
                        if  (match.lnum ~= range_start[1] or match.byteidx >= range_start[2])
                        and (match.lnum ~= range_end[1] or match.byteidx <= range_end[2])
                        then
                                api.nvim_mcursor (0, { match.lnum, match.byteidx })
                        end
                end
                api.nvim_win_set_cursor (0, Custom.cursor_before_operator)
        end
end

-- vim.keymap.set ("n", "qr",  [[viwo<Esc><Cmd>lua require("multicursor").cword_operator()<CR>1q=g@]])
-- vim.keymap.set ("n", "qrr", [[viwo<Esc><Cmd>lua require("multicursor").cword_operator()<CR>1q=g@_]])
-- vim.keymap.set ("x", "qr",  [[<Esc><Cmd>lua require("multicursor").cword_operator(true)<CR>1q=g@]])
-- vim.keymap.set ("x", "qrr", [[<Esc><Cmd>lua require("multicursor").cword_operator(true)<CR>1q=g@_]])

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
return {
        ns    = ns,
        align = align,
}
