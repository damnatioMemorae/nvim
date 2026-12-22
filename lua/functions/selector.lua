local misc = require "utils.misc"

local _orig_selector = vim.ui.select
local is_opened
local function selector(items, opts, onChoice)
        if not items then return end
        opts = opts or {}
        if is_opened and vim.api.nvim_win_is_valid (is_opened) then vim.api.nvim_win_close (is_opened, true) end
        local fmt                 = opts.format_item or tostring
        local formatted           = map (items) (function(item, i)
                return ("  %d. %s"):format (i, tostring (fmt (item)))
        end) ---@diagnostic disable-line: missing-return-value
        local buf                 = vim.api.nvim_create_buf (false, true)
        local prompt              = opts.prompt or "Select:"
        local win                 = winq (buf) {
                anchor   = "NW",
                col      = 0,
                row      = 0,
                height   = math.min (math.max (1, #items), 20),
                border   = opts.prompt and { "", " ", "", "", "", "", "", "" } or Border,
                relative = "cursor",
                style    = "minimal",
                title    = prompt,
                width    = math.max (10, math.max (vim.fn.strdisplaywidth (prompt), unpack (map (formatted) (vim.fn.strdisplaywidth))) + 2) }
        is_opened                 = win
        vim.bo[buf].ft            = "selector"
        vim.wo[win].scrolloff     = 0
        vim.wo[win].sidescrolloff = 0
        vim.wo[win].wrap          = false
        vim.wo[win].winfixbuf     = true
        vim.wo[win].cursorline    = true
        vim.wo[win].winhighlight  = "CursorLine:Visual"
        vim.bo[buf].modifiable    = true
        misc.Lines.insert { false, buf } { 0, -1 } (formatted)
        vim.bo[buf].modifiable = false
        vim.iter (items)
            :enumerate ()
            :each (function(_)
                    vim.hl.range (buf, vim.api.nvim_create_namespace "USER: Selector", "Special",
                                  { _ - 1, 1 }, { _ - 1, #tostring (_) + 3 })
            end)
        local closed = false
        local function close(item, idx)
                if closed then return end
                if vim.api.nvim_win_is_valid (win) then vim.api.nvim_win_close (win, true) end
                if is_opened == win then is_opened = nil end
                if onChoice then
                        vim.bo[buf].modifiable = true
                        onChoice (item, idx)
                        vim.bo[buf].modifiable = false
                end
        end
        kmq { "q", T (close) (nil, nil), nowait = true, buf = buf }
        kmq { "<Esc>", T (close) (nil, nil), buf = buf }
        kmq { "<CR>", function()
                local idx = vim.api.nvim_win_get_cursor (win)[1]
                close (items[idx], vim.api.nvim_win_get_cursor (win)[1])
        end, buf = buf }
        kmq { "l", function()
                local idx = vim.api.nvim_win_get_cursor (win)[1]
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
                                        vim.bo[buf].modifiable = true
                                        onChoice (nil, nil)
                                        vim.bo[buf].modifiable = false
                                end
                        end
                end }
end

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
vim.ui.select = selector
