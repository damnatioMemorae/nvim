local api   = vim.api
local cmd   = vim.cmd
local iter  = vim.iter
local mc_ns = api.nvim_create_namespace "nvim.multicursor"

local function mcGet()
        return iter(api.nvim_buf_get_extmarks(0, mc_ns, 0, -1, {}))
            :map(function(mark) return { mark[2] + 1, mark[3] } end)
            :totable()
end

local function mcClear()
        api.nvim_buf_clear_namespace(0, mc_ns, 0, -1)
end

local function mcAdd(_)
        return function()
                local cursors      = mcGet()
                local cur          = api.nvim_win_get_cursor(0)
                local row_i, col_i = cur[1], cur[2]
                iter(cursors)
                    :each(function(pos)
                            local row = pos[1]
                            if _ > 0 and row > row_i then row_i = row end
                            if _ < 0 and row < row_i then row_i = row end
                    end)
                local row = row_i + _
                if row < 1 or row > api.nvim_buf_line_count(0) then return end
                iter(cursors)
                    :each(function(pos) if pos[1] == row and pos[2] == col_i then return end end)
                api.nvim_mcursor(0, { row, col_i })
                cmd "normal! 1q="
        end
end

local function mcDel(_)
        return function()
                local cursors      = mcGet()
                local cur          = api.nvim_win_get_cursor(0)
                local row_i, col_i = cur[1], cur[2]
                local index
                local row_tgt
                iter(cursors)
                    :enumerate()
                    :map(function(i, pos)
                            local row = pos[1]
                            if _ > 0 and row > row_i then
                                    if not row_tgt or row > row_tgt then
                                            row_tgt = row
                                            index   = i
                                    end
                            elseif _ < 0 and row < row_i then
                                    if not row_tgt or row < row_tgt then
                                            row_tgt = row
                                            index   = i
                                    end
                            end
                    end)
                if not index then return end
                table.remove(cursors, index)
                api.nvim_buf_clear_namespace(0, mc_ns, 0, -1)
                iter(cursors):each(function(pos) api.nvim_mcursor(0, pos) end)
                api.nvim_win_set_cursor(0, { row_i, col_i })
                cmd "normal! 1q="
        end
end

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
return {
        mcClear = mcClear,
        mcAdd   = mcAdd,
        mcDel   = mcDel,
}
