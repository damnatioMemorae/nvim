local T = require "utils.luq".applicator.thunk

local o   = vim.o
local bo  = vim.bo
local fn  = vim.fn
local ui  = vim.ui
local wo  = vim.wo
local api = vim.api
local cmd = vim.cmd

local _orig_input = ui.input
--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

local is_opened
local history = {}
local function input(opts, onConfirm)
        opts     = opts or {}
        opts.win = opts.win or {}
        if is_opened and api.nvim_win_is_valid (is_opened) then
                api.nvim_win_close (is_opened, true)
        end
        opts.prompt           = vim.trim (opts.prompt or "Input")
        opts.prompt           = opts.prompt_pos == "title"
            and opts.prompt:gsub (":$", "")
            or opts.prompt
        local width           = math.floor (o.columns * 0.5)
        local buf             = api.nvim_create_buf (false, true)
        local win             = api.nvim_open_win (buf, true, {
                relative = "editor",
                style    = "minimal",
                -- border   = Border.Default.Normal,
                border   = Border.Default.None,
                title    = opts.prompt,
                -- width    = width,
                width    = o.columns,
                height   = 1,
                col      = math.floor ((o.columns - width) * 0.5),
                -- row      = math.floor (o.lines * 0.2),
                row      = o.lines,
        })
        is_opened             = win
        bo[buf].buftype       = "nofile"
        bo[buf].bufhidden     = "wipe"
        bo[buf].swapfile      = false
        bo[buf].ft            = opts.win.ft or "input"
        wo[win].scrolloff     = 0
        wo[win].sidescrolloff = 0
        wo[win].wrap          = false
        wo[win].winfixbuf     = true
        wo[win].cursorline    = true
        -- wo[win].winhighlight  = "Normal:Normal,FloatBorder:Normal"
        local function get()
                return api.nvim_buf_get_lines (buf, 0, 1, false)[1] or ""
        end
        local function set(text)
                if closed then return end
                text = text or ""
                api.nvim_buf_set_lines (buf, 0, -1, false, { text })
                api.nvim_win_set_cursor (win, { 1, #text })
        end
        local closed = false
        local query  = opts.default or ""
        local idx    = #history + 1
        local function close(value)
                if closed then return end
                closed = true
                if is_opened == win then is_opened = nil end
                if api.nvim_win_is_valid (win) then api.nvim_win_close (win, true) end
                if onConfirm then vim.schedule (T (onConfirm) (value)) end
        end
        local function confirm()
                if closed then return end
                cmd.stopinsert ()
                local value = get ()
                if #history <= 100 and value ~= "" and history[#history] ~= value then
                        history[#history + 1] = value
                end
                close (value)
        end
        local function prev()
                if idx <= 1 then return end
                if idx == #history + 1 then query = get () end
                idx = idx - 1
                set (history[idx])
        end
        local function next()
                if idx > #history then return end
                idx = idx + 1
                case (idx) {
                        [#history + 1] = T (set) (query),
                        _              = T (set) (history[idx]) }
        end
        kmq { "<Up>", prev, buf = buf, mode = "i" }
        kmq { "<Down>", next, buf = buf, mode = "i" }
        kmq { "q", "", noremap = true, buf = buf, callback = T (close) (nil) }
        kmq { "<CR>", "", noremap = true, buf = buf, callback = confirm, mode = "i" }
        kmq { "<CR>", "", noremap = true, buf = buf, callback = confirm }
        kmq { "<Esc>", "", noremap = true, buf = buf, callback = T (close) (nil) }
        auq "WinClosed" { pattern = tostring (win), once = true, callback = function()
                if not closed then
                        closed = true
                        if is_opened == win then is_opened = nil end
                        if onConfirm then vim.schedule (T (onConfirm) (nil)) end
                end
        end }
        set (opts.default)
        case (fn.mode ()) {
                i = T (cmd.startinsert) { bang = true },
                _ = T (cmd.startinsert) () }
        return query
end

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
ui.input = input
