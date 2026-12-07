local T = require "utils.luq".applicator.thunk

local bo   = vim.bo
local fn   = vim.fn
local ui   = vim.ui
local wo   = vim.wo
local api  = vim.api
local iter = vim.iter

local _orig_selector = ui.select
--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

local is_opened
local ns = api.nvim_create_namespace "User: Selector"
local function selector(items, opts, onChoice)
        if not items then return end
        opts = opts or {}
        if is_opened and api.nvim_win_is_valid (is_opened) then api.nvim_win_close (is_opened, true) end
        local fmt             = opts.format_item or tostring
        local formatted       = iter (items)
            :enumerate ()
            :map (function(idx, item) return ("  %d. %s"):format (idx, tostring (fmt (item))) end) ---@diagnostic disable-line: missing-return-value
            :totable ()
        local buf             = api.nvim_create_buf (false, true)
        local prompt          = opts.prompt or "Select:"
        local win             = winq (buf) {
                anchor   = "NW",
                col      = 0,
                row      = 0,
                height   = math.min (math.max (1, #items), 20),
                border   = opts.prompt and { "", " ", "", "", "", "", "", "" } or Border,
                relative = "cursor",
                style    = "minimal",
                title    = prompt,
                width    = math.max (10, math.max (fn.strdisplaywidth (prompt), unpack (iter (formatted)
                        :map (fn.strdisplaywidth)
                        :totable ())) + 2) }
        is_opened             = win
        bo[buf].ft            = "selector"
        wo[win].scrolloff     = 0
        wo[win].sidescrolloff = 0
        wo[win].wrap          = false
        wo[win].winfixbuf     = true
        wo[win].cursorline    = true
        wo[win].winhighlight  = "CursorLine:Visual"
        bo[buf].modifiable    = true
        api.nvim_buf_set_lines (buf, 0, -1, false, formatted)
        bo[buf].modifiable = false
        iter (items)
            :enumerate ()
            :each (function(idx) vim.hl.range (buf, ns, "Special", { idx - 1, 1 }, { idx - 1, #tostring (idx) + 3 }) end)
        local closed = false
        local function close(item, idx)
                if closed then return end
                if api.nvim_win_is_valid (win) then api.nvim_win_close (win, true) end
                if is_opened == win then is_opened = nil end
                if onChoice then
                        bo[buf].modifiable = true
                        onChoice (item, idx)
                        bo[buf].modifiable = false
                end
        end
        kmq { "q", T (close) (nil, nil), nowait = true, buf = buf }
        kmq { "<Esc>", T (close) (nil, nil), buf = buf }
        kmq { "<CR>", function()
                local idx = api.nvim_win_get_cursor (win)[1]
                close (items[idx], api.nvim_win_get_cursor (win)[1])
        end, buf = buf }
        kmq { "l", function()
                local idx = api.nvim_win_get_cursor (win)[1]
                close (items[idx], idx)
        end, buf = buf }
        auq "WinClosed" {
                pattern  = tostring (win),
                once     = true,
                callback = function()
                        if not closed then
                                closed = true
                                if is_opened == win then is_opened = nil end
                                if onChoice then
                                        bo[buf].modifiable = true
                                        onChoice (nil, nil)
                                        bo[buf].modifiable = false
                                end
                        end
                end }
end

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
ui.select = selector
