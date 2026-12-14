local _orig_input = vim.ui.input
--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

local is_opened
local history = {}
local function input(opts, onConfirm)
        opts     = opts or {}
        opts.win = opts.win or {}
        if is_opened and vim.api.nvim_win_is_valid (is_opened) then
                vim.api.nvim_win_close (is_opened, true)
        end
        local width                  = math.floor (vim.o.columns * 0.5)
        local buf                    = vim.api.nvim_create_buf (false, true)
        local win_cfg                = {
                relative = opts.win.relative or "editor",
                style    = opts.win.style or "minimal",
                border   = opts.win.border or Border.Default.Normal,
                title    = opts.win.title or "",
                width    = opts.win.width or width,
                height   = opts.win.height or 1,
                col      = opts.win.col or math.floor ((vim.o.columns - width) * 0.5),
                row      = opts.win.row or math.floor (vim.o.lines * 0.2),
        }
        local win                    = winq (buf) (win_cfg)
        is_opened                    = win
        vim.bo[buf].buftype          = "nofile"
        vim.bo[buf].bufhidden        = "wipe"
        vim.bo[buf].swapfile         = false
        vim.bo[buf].ft               = opts.win.ft or "input"
        vim.wo[win].scrolloff        = 0
        vim.wo[win].sidescrolloff    = 0
        vim.wo[win].wrap             = false
        vim.wo[win].winfixbuf        = true
        vim.wo[win].cursorline       = true
        -- wo[win].winhighlight  = "Normal:Normal,FloatBorder:Normal"
        local prompt_text, prompt_hl = case (opts.prompt) {
                [X.lenq (2)] = function(_) return fst (_), snd (_) end,
                _            = function(_) return id (_), "Special" end }
        vim.api.nvim_buf_set_extmark (buf, vim.api.nvim_create_namespace "USER: Input", 0, 0, {
                virt_text_pos = "inline",
                right_gravity = false,
                virt_text     = { { case (vim.trim (prompt_text)) {
                        [X.nilq] = " Input: ",
                        [""]     = " ",
                        _        = require "utils.misc".surWith " " }, prompt_hl } },
        })
        local function get()
                return vim.api.nvim_buf_get_lines (buf, 0, 1, false)[1] or ""
        end
        local function set(text)
                text = text or ""
                vim.api.nvim_buf_set_lines (buf, 0, -1, false, { text })
                vim.api.nvim_win_set_cursor (win, { 1, #text })
                -- api.nvim_win_call (win, function() cmd "normal A" end)
        end
        local closed = false
        local query  = opts.default or ""
        local idx    = #history + 1
        local function close(value)
                if closed then return end
                closed = true
                if is_opened == win then is_opened = nil end
                if vim.api.nvim_win_is_valid (win) then vim.api.nvim_win_close (win, true) end
                if onConfirm then vim.schedule (T (onConfirm) (value)) end
        end
        local function confirm()
                if closed then return end
                vim.cmd.stopinsert ()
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
        kmq { "q", "", nowait = true, noremap = true, buf = buf, callback = T (close) (nil) }
        kmq { "<CR>", "", nowait = true, noremap = true, buf = buf, callback = confirm, mode = "i" }
        kmq { "<CR>", "", nowait = true, noremap = true, buf = buf, callback = confirm }
        kmq { "<Esc>", "", nowait = true, noremap = true, buf = buf, callback = T (close) (nil) }
        auq "WinClosed" { pattern = tostring (win), once = true, callback = function()
                if not closed then
                        closed = true
                        if is_opened == win then is_opened = nil end
                        if onConfirm then vim.schedule (T (onConfirm) (nil)) end
                end
        end }
        set (opts.default)
        case (vim.fn.mode ()) {
                i = T (vim.cmd.startinsert) { bang = true },
                _ = T (vim.cmd.startinsert) () }
        return query
end

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
vim.ui.input = input
