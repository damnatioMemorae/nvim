vim.g.quickfix_mode = "c"

---- HIGHLIGHTS ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------
hlq
"Qf"
    { "LineNr", "String" }
    { "Match", "CurSearch" }
    { "Filename", "Directory" }

---- TEXT ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
local function getLines(ttt)
        local lines = {}
        for _, tt in ipairs (ttt) do
                local line = ""
                for _, t in ipairs (tt) do
                        line = line..t[1]
                end
                table.insert (lines, line)
        end
        return lines
end

local function shortPath(path)
        local sep       = string.sub (package.config, 1, 1)
        local as_raw    = { "nvim$" }
        local fmod      = curry (vim.fn.fnamemodify, 2) (path)
        local name      = case (fmod ":.") {
                [X.self] = T (fmod) ":~",
                _        = T () }
        local is_raw    = function(str) ---@param str string
                for _, pattern in ipairs (as_raw) do
                        if string.match (str, pattern) then return true end
                end
                return false
        end
        local parts     = vim.split (name, sep, { trimempty = true })
        local shortened = map (parts) (function(part, i)
                return guard {
                        { is_raw (part) or i == 1 or i == #parts, T (part) },
                        { string.match (part, "^%."),             T (vim.fn.strcharpart) (part, 0, 2) },
                        T (vim.fn.strcharpart) (part, 0, 1) }
        end)
        return table.concat (shortened, sep)
end

local function applyHighlights(bufnr, ttt)
        local ns = vim.api.nvim_create_namespace "QfList"
        vim.api.nvim_buf_clear_namespace (bufnr, ns, 0, -1)
        for i, tt in ipairs (ttt) do
                local col = 0
                for _, t in ipairs (tt) do
                        vim.hl.range (bufnr, ns, t[2], { i - 1, col }, { i - 1, col + #t[1] })
                        col = col + #t[1]
                end
        end
end

local function quickfixtextfunc(info)
        local type_hilights = {
                E     = "DiagnosticSignError",
                W     = "DiagnosticSignWarn",
                I     = "DiagnosticSignInfo",
                N     = "DiagnosticSignHint",
                H     = "DiagnosticSignHint",
                error = "DiagnosticSignError",
        }
        local what = { id = info.id, items = 1, qfbufnr = 1 }
        local list = case (info.quickfix) {
                [1] = T (vim.fn.getqflist) (what),
                _   = T (vim.fn.getloclist) (info.winid, what) }
        local prep = function(_) ---@param _ vim.fn.getqflist.ret.item
                local hl      = type_hilights[_.type]
                local col     = _.lnum > 0 and _.col.."" or ""
                local text    = _.text:gsub ("^%s+", "")
                local lnum    = _.lnum > 0 and _.lnum..":" or ""
                local prefix  = _.type ~= "" and _.type..":" or ""
                local current = vim.api.nvim_get_current_buf ()
                local bufname = vim.fn.bufname (_.bufnr)
                local fname   = _.lnum > 0 and case (_.bufnr) {
                        [current] = { "["..shortPath (bufname).."]:", "Special" },
                        _         = { shortPath (bufname)..":", type_hilights[_.type] or "QfFilename" } } or nil
                return {
                        { prefix, hl },
                        fname,
                        { lnum,   "QfLineNr" },
                        { col,    "QfLineNr" },
                        { " ",    "Default" },
                        { text,   "QfText" },
                }
        end
        local ttt = map (list.items) (prep)
        vim.schedule (T (applyHighlights) (list.qfbufnr, ttt))
        return getLines (ttt)
end

---- KEYMAPS -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
local function item(what)
        return function(fallback)
                local prefix = "silent "..vim.g.quickfix_mode
                pcmd (prefix..what) (prefix..fallback)
                vim.cmd "normal! zv"
        end
end
local function toggle(key, h, w)
        local function perc(_) return function(__) return math.floor (vim.o[_] * __ * 0.01) end end
        local prefix   = "silent! "..vim.g.quickfix_mode
        local list_win = case (vim.g.quickfix_mode) {
                c = T (vim.fn.getqflist) { winid = true },
                l = T (vim.fn.getloclist) (0, { winid = true }) }
        vim.cmd (list_win.winid ~= 0 and prefix.."close" or prefix.."open")
        case (vim.bo.buftype) { quickfix = function()
                vim.api.nvim_win_set_config (list_win.winid, case (key) {
                        [X.lower] = { split = "below", height = perc "lines" (h or 50) },
                        [X.upper] = { split = "right", width = perc "columns" (w or 50) } })
        end }
end

foreach { "q", "Q" } (function(_) keymapq { "<leader>".._, T (toggle) (_, 30, 30), desc = "USER: Toggle List" } end)
kmq
{ "<LocalLeader>q", Toggle.qfMode, desc = "USER: Toggle List quickfix_mode" }
    { "<M-Y>", pcmd ("silent "..vim.g.quickfix_mode.."older"), desc = "USER: List older" }
    { "<M-y>", pcmd ("silent "..vim.g.quickfix_mode.."newer"), desc = "USER: List newer" }
    { "<M-U>", T (item "prev") "last", desc = "USER: List item prev" }
    { "<M-u>", T (item "next") "first", desc = "USER: List item next" }
    { "<M-I>", T (item "Nfile") "last", desc = "USER: List file prev" }
    { "<M-i>", T (item "nfile") "first", desc = "USER: List file next" }

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
vim.o.quickfixtextfunc = quickfixtextfunc
vim.cmd "packadd cfilter"
cmq "Filter" (function(opts)
        local bang = ""
        if opts.bang then bang = "!" end
        vim.cmd (string.format (vim.g.quickfix_mode:upper ().."filter%s %s", bang, opts.args))
end) {}
