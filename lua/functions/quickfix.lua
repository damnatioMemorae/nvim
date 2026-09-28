local g         = vim.g
local o         = vim.o
local bo        = vim.bo
local fn        = vim.fn
local api       = vim.api
local cmd       = vim.cmd
local iter      = vim.iter
local augroup   = api.nvim_create_augroup("quickfix", { clear = true })
g.quickfix_mode = "c"

local p = require "utils.functional".predicates
local T = require "utils.functional".matching.thunk

---- HIGHLIGHTS ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------

linq
"Qf"
    { "LineNr", "String" }
    { "Match", "CurSearch" }
    { "Filename", "Directory" }

---- TEXT ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

local ns = api.nvim_create_namespace "QfList"
local type_hilights = {
        E     = "DiagnosticSignError",
        W     = "DiagnosticSignWarn",
        I     = "DiagnosticSignInfo",
        N     = "DiagnosticSignHint",
        H     = "DiagnosticSignHint",
        error = "DiagnosticSignError",
}
local function getLines(ttt)
        local lines = {}
        for _, tt in ipairs(ttt) do
                local line = ""
                for _, t in ipairs(tt) do
                        line = line .. t[1]
                end
                table.insert(lines, line)
        end
        return lines
end
local function shortPath(path)
        local sep         = string.sub(package.config, 1, 1)
        local as_raw      = { "nvim$" }
        local fmod        = curry(fn.fnamemodify, 2)(path)
        local name        = match(fmod ":.") {
                [p.self] = T(fmod) ":~",
                _        = T()(),
        }
        local is_raw      = function(str)
                for _, pattern in ipairs(as_raw) do
                        if string.match(str, pattern) then return true end
                end
                return false
        end
        local parts       = vim.split(name, sep, { trimempty = true })
        local strcharpart = T(fn.strcharpart)
        local shortened   = iter(parts)
            :enumerate()
            :map(function(i, part)
                    return guard {
                            is_raw(part) or i == 1 or i == #parts, T(part),
                            string.match(part, "^%."), strcharpart(part, 0, 2),
                            strcharpart(part, 0, 1) }
            end)
            :totable()
        return table.concat(shortened, sep)
end
local function applyHighlights(bufnr, ttt)
        api.nvim_buf_clear_namespace(bufnr, ns, 0, -1)
        for i, tt in ipairs(ttt) do
                local col = 0
                for _, t in ipairs(tt) do
                        vim.hl.range(bufnr, ns, t[2], { i - 1, col }, { i - 1, col + #t[1] })
                        col = col + #t[1]
                end
        end
end
o.quickfixtextfunc = function(info)
        local what = { id = info.id, items = 1, qfbufnr = 1 }
        local list = match(info.quickfix) {
                [1] = T(fn.getqflist)(what),
                _   = T(fn.getloclist)(info.winid, what),
        }
        local prep = function(_)
                local hl      = type_hilights[_.type]
                local col     = _.lnum > 0 and _.col .. "" or ""
                local text    = _.text:gsub("^%s+", "")
                local lnum    = _.lnum > 0 and _.lnum .. ":" or ""
                local prefix  = _.type ~= "" and _.type .. ":" or ""
                local current = api.nvim_get_current_buf()
                local bufname = fn.bufname(_.bufnr)
                local fname   = _.lnum > 0 and match(_.bufnr) {
                        [current] = { "[" .. shortPath(bufname) .. "]:", "Special" },
                        _         = { shortPath(bufname) .. ":", type_hilights[_.type] or "QfFilename" },
                } or nil
                return {
                        { prefix, hl },
                        fname,
                        { lnum,   "QfLineNr" },
                        { col,    "QfLineNr" },
                        { " ",    "Default" },
                        { text,   "QfText" },
                }
        end
        local ttt = iter(list.items)
            :map(function(item) return prep(item) end)
            :totable()
        vim.schedule(function() applyHighlights(list.qfbufnr, ttt) end)
        return getLines(ttt)
end

---- AUTOCMD -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

auq "QuickFixCmdPre" {
        group    = augroup,
        callback = function()
                o.eventignore = "all"
                o.lazyredraw  = true
        end,
}
auq "QuickFixCmdPost" {
        group    = augroup,
        callback = function()
                o.eventignore = ""
                o.lazyredraw  = false
        end,
}

---- KEYMAPS -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

local jump   = function(dir)
        return function()
                pcmd("l" .. dir)("c" .. dir)
                cmd "normal! zv"
                cmd "wincmd p"
        end
end
local item   = function(what)
        return function(fallback)
                return function()
                        local prefix = "silent " .. g.quickfix_mode
                        pcmd(prefix .. what)(prefix .. fallback)
                        cmd "normal! zv"
                end
        end
end
local toggle = function(key, h, w)
        local function perc(_) return function(__) return math.floor(o[_] * __ * 0.01) end end
        return function()
                local prefix   = "silent! " .. g.quickfix_mode
                local split    = match(key) {
                        [p.lower] = { "", "resize " .. perc "lines" (h or 50) },
                        [p.upper] = { "wincmd L", "vertical resize " .. perc "columns" (w or 50) },
                }
                local list_win = match(g.quickfix_mode) {
                        c = function() return fn.getqflist { winid = true }.winid ~= 0 end,
                        l = function() return fn.getloclist(0, { winid = true }).winid ~= 0 end,
                }
                cmd(list_win and prefix .. "close" or prefix .. "open")
                match(bo.buftype) {
                        quickfix = function()
                                cmd(split[1])
                                cmd(split[2])
                                cmd "wincmd p"
                        end,
                }
        end
end

bufq { "qq", jump "first", desc = "List 1st", ft = "qf" }
bufq { "Q", jump "last", desc = "List last", ft = "qf" }
iter { "q", "Q" }:each(function(_) keymapq { "<leader>" .. _, toggle(_, 30, 25), desc = "Toggle List" } end)
kq
""
    { "qd", pcmd(g.quickfix_mode .. "expr []"), desc = "List clear" }
    { "<M-Y>", pcmd("silent " .. g.quickfix_mode .. "older"), desc = "List older" }
    { "<M-y>", pcmd("silent " .. g.quickfix_mode .. "newer"), desc = "List newer" }
    { "<M-U>", item "prev" "last", desc = "List item prev" }
    { "<M-u>", item "next" "first", desc = "List item next" }
    { "<M-I>", item "Nfile" "last", desc = "List file prev" }
    { "<M-i>", item "nfile" "first", desc = "List file next" }
    { "<LocalLeader>q", Toggle.qfMode, desc = "Toggle List quickfix_mode" }

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
cmd "packadd cfilter"
cmq "Filter" {} (function(opts)
        local bang = ""
        if opts.bang then bang = "!" end
        cmd(string.format(g.quickfix_mode:upper() .. "filter%s %s", bang, opts.args))
end)
