local T   = require "utils.luq".applicator.thunk
local reg = require "utils.misc".visLines

local g      = vim.g
local o      = vim.o
local bo     = vim.bo
local fn     = vim.fn
local ui     = vim.ui
local api    = vim.api
local lsp    = vim.lsp
local net    = vim.net
local json   = vim.json
local levels = vim.log.levels

---- ABBR ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
local lambda = abbr "\\"
lambda "la"
lambda "lb"
lambda "ll"

---- HOOGLE --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
local init_state = {
        win     = nil,
        query   = nil,
        count   = 1,
        total   = 0,
        results = {},
        loading = false,
}
local state      = init_state
local req_id     = 0

---- HELPERS -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
local decode       = function(body)
        local ok, res = pcall (json.decode, body)
        return ok and type (res) == "table" and res or nil
end
local entities     = function(text)
        return text
            :gsub ("&gt;", ">")
            :gsub ("&lt", "<")
            :gsub ("&quot", '"')
            :gsub ("&&39", "'")
            :gsub ("&amp", "&")
            :gsub ("&nbsp;", " ")
end
local sig          = function(text)
        return entities (text or ""):gsub ("<[^>]+>", "")
end
local code         = function(code)
        return "\n```haskell\n"..code:gsub ("^%s*\n", ""):gsub ("\n%s*$", "").."\n```\n"
end
local doc          = function(text)
        return entities (
                    (text or "")
                    :gsub ("\r\n?", "\n")
                    :gsub ("<pre[^>]*>(.-)</pre>", code)
                    :gsub ("<tt[^>]*>(.-)</tt>", "%1")
                    :gsub ("<h4[^>]*>%s*<b>(.-)</b>%s*</h4>", "\n### %1\n")
                    :gsub ("<b>(.-)</b>", "**%1**")
                    :gsub ("<i>(.-)</i>", "*%1*")
                    :gsub ("<a[^>]*>(.-)</a>", "`%1`")
                    :gsub ("<[^>]->", ""))
            :gsub ("%-%&gt;", "->")
            :gsub ("[ \t]+\n", "\n")
            :gsub ("\n%s*\n%s*\n+", "\n\n")
            :gsub ("^%s+", "")
            :gsub ("%s+$", "")
            :gsub (">>> ", ";;; ")
end
local format       = function(res)
        local item  = sig (res.item)
        local mod   = res.module or {}
        local pkg   = res.package or {}
        local docs  = doc (res.docs)
        local lines = { "```haskell", item, "```" }
        if mod.name and mod.name ~= "" then
                vim.list_extend (lines, {
                        "---", docs, "---",
                        "Module:  ["..mod.name.."]("..(mod.url or "")..")",
                        "Package: ["..pkg.name.."]("..(pkg.url or "")..")" })
        end
        return lines
end
local is_win_valid = function(win)
        return win and api.nvim_win_is_valid (win)
end
local res_title    = function(cnt, total)
        return ("%d/%d"):format (cnt, total)
end
local prev_index   = function(cnt, total)
        return (cnt - 2) % total + 1
end
local next_index   = function(cnt, total)
        return cnt % total + 1
end

---- FLOATING WINDOW -----------------------------------------------------------------------------------------------------------------------------------------------------------------------
local function closeFloat(win)
        if is_win_valid (win) then api.nvim_win_close (win, true) end ---@diagnostic disable-line: param-type-mismatch
end

local function openFloat(lines, config)
        local buf, win     = lsp.util.open_floating_preview (lines, "markdown", vim.tbl_extend ("keep", config or {}, {
                title_pos    = "right",
                close_events = { "ModeChanged", "CursorMoved", "CursorMovedI", "InsertCharPre" },
                focusable    = true,
                border       = Border.Default.Normal,
                max_width    = math.floor (o.columns * 0.7),
                max_height   = 35,
                anchor_bias  = "below",
                relative     = "cursor",
        }))
        bo[buf].modifiable = false
        bo[buf].filetype   = "markdown"
        return win
end

---- HTTP ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
local function fetch(query, callback)
        if not query then return end
        -- local url = "https://hoogle.haskell.org/?mode=json&hoogle="..vim.uri.encode (query)
        local url = "https://hoogle.haskell.org/?mode=json&hoogle="..(query and vim.uri.encode (query) or "")
        net.request ("GET", url, {}, function(err, res)
                if err then return vim.schedule (T (callback) (nil, tostring (err))) end
                local results = decode (res.body)
                if not results then return vim.schedule (T (callback) (nil, "Failed to parse Hoogle response")) end
                vim.schedule (T (callback) (results))
        end)
end

---- SEARCH --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
local function show(cnt)
        local total = #state.results
        if total == 0 then return end
        local current = math.max (1, math.min (cnt, total))
        local lines   = format (state.results[current])
        closeFloat (state.win)
        local win = openFloat (lines, { title = res_title (current, total) })
        state     = vim.tbl_extend ("force", state, { win = win, count = current, total = total })
end

local function search(query)
        if state.query == query then
                if #state.results > 0 then show (state.count) end
                if state.loading then if is_win_valid (state.win) then api.nvim_set_current_win (state.win) end end
                return
        end
        req_id   = req_id + 1
        local id = req_id
        state    = { query = query, results = {}, count = 1, total = 0, loading = true }
        fetch (query, function(results, err)
                if id ~= req_id then return end
                if not results then
                        state = vim.tbl_extend ("force", state, { loading = false })
                        return vim.notify (err, levels.ERROR)
                end
                if #results == 0 then
                        state = vim.tbl_extend ("force", state, { results = {}, total = 0, loading = false })
                        return vim.notify ("No Hoogle results for "..query)
                end
                state = vim.tbl_extend ("force", state, {
                        results = results,
                        total   = #results,
                        count   = 1,
                        loading = false,
                })
                show (1)
        end)
end

---- CONTROL -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
local function visual()
        local lines = reg ()
        local query = table.concat (lines, "\n"):gsub ("^%s+", ""):gsub ("%s+$", "")
        if query == "" then return end
        return vim.schedule (T (search) (query))
end

local function toggle()
        if is_win_valid (state.win) then return api.nvim_set_current_win (state.win) end
        return search (fn.expand "<cword>")
end

local function cycle(with)
        if not is_win_valid (state.win) then return end
        if not state.query or state.total < 2 then return end
        show (case (with) {
                prev = T (prev_index) (state.count, state.total),
                next = T (next_index) (state.count, state.total) })
end

---- KEYMAPS -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
local nx  = { "n", "x" }
local cfg = {
        { prompt = "",        win = { ft = "haskell" } },
        { prompt = "hoogle:", win = { ft = "haskell", border = Border.Default.None, width = vim.o.columns, col = vim.o.columns, row = vim.o.lines } },
}
bkmq { "J", toggle }
bkmq { "J", visual, mode = "x" }
bkmq { "<M-k>", T (cycle) "prev", mode = nx }
bkmq { "<M-j>", T (cycle) "next", mode = nx }
bkmq { "<M-Up>", T (cycle) "prev", mode = nx }
bkmq { "<M-Down>", T (cycle) "next", mode = nx }
bkmq { "<leader>j", function()
        if g.hoogle_last_query == "" or g.hoogle_last_query == nil then
                ui.input (cfg[2], function(_)
                        search (_)
                        g.hoogle_last_query = _
                end)
        end
        search (g.hoogle_last_query)
end }
bkmq { "<leader>J", function()
        ui.input (cfg[2], function(_)
                search (_)
                g.hoogle_last_query = _
        end)
end }

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
-- lsp.enable "hls"
