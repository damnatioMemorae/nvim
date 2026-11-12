local o      = vim.o
local v      = vim.v
local fn     = vim.fn
local fs     = vim.fs
local ui     = vim.ui
local api    = vim.api
local cmd    = vim.cmd
local levels = vim.log.levels

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

local border_width  = 1
local show_dotfiles = true

hlq "MiniFiles"
{ "TitleFocused", "Directory" }
    { "Title", "Directory" }
    { "Normal", "Normal" }
    { "Border", "Normal" }
    { "BorderModified", "Normal" }
    { "CursorLine", "Visual" }

local function open()
        local mf = require "mini.files"
        return not mf.close () and mf.open ()
end
local function current()
        local mf = require "mini.files"
        local _  = mf.close () or mf.open (api.nvim_buf_get_name (0), false)
        vim.defer_fn (mf.reveal_cwd, 30)
end
local function toggleDotfiles()
        local show       = function(_) return true end
        local hide       = function(_) return not vim.startswith (_.name, ".") end
        show_dotfiles    = not show_dotfiles
        local new_filter = show_dotfiles and show or hide
        require "mini.files".refresh { content = { filter = new_filter } }
end
local function mapSplit(buf)
        return function(lhs)
                return function(dir)
                        local desc = "Split "..dir
                        local rhs  = function()
                                local mf         = require "mini.files"
                                local cur_target = mf.get_explorer_state ().target_window
                                local new_target = api.nvim_win_call (cur_target, function()
                                        cmd (dir.." split")
                                        return api.nvim_get_current_win ()
                                end)
                                mf.set_target_window (new_target)
                        end
                        keymapq { lhs, rhs, buf = buf, desc = desc }
                end
        end
end
local function setCwd()
        local path = (require "mini.files".get_fs_entry () or {}).path
        if path == nil then return vim.notify "Cursor is not on valid entry" end
        fn.chdir (fs.dirname (path))
end
local function yankPath()
        local path = (require "mini.files".get_fs_entry () or {}).path
        if path == nil then return vim.notify "Cursor is not on valid entry" end
        vim.notify ("Yanked: "..path)
        fn.setreg (v.register, path)
end
local function uiOpen()
        ui.open (require "mini.files".get_fs_entry ().path)
end
local function prefix(fsEntry)
        if not fsEntry or not fsEntry.path then return "", "" end
        local is_dir = fsEntry.fs_type == "directory"
        local icon   = require "plugins.real-icons".makeIcon (fsEntry.path) (is_dir and "directory" or "file")
        return icon[1], icon[2]
end
local function setMark(id)
        return function(path) return function(desc) require "mini.files".set_bookmark (id, path, { desc = desc }) end end
end
local function layout(args)
        return function(width)
                return function(height)
                        local state   = require "mini.files".get_explorer_state () or {}
                        local win_ids = vim.tbl_map (function(t) return t.win_id end, state.windows or {})
                        local function idx(winId)
                                for i, id in ipairs (win_ids) do
                                        if id == winId then return i end
                                end
                        end
                        local widths          = { width, width }
                        local this_win_idx    = idx (args.data.win_id)
                        local focused_win_idx = idx (api.nvim_get_current_win ())
                        local idx_offset      = this_win_idx - focused_win_idx
                        local i               = math.abs (idx_offset) + 1
                        local win_conf        = api.nvim_win_get_config (args.data.win_id)
                        win_conf.width        = i <= #widths and widths[i] or widths[#widths]
                        if this_win_idx and focused_win_idx then
                                local offset = 0
                                for j = 1, math.abs (idx_offset), 1 do
                                        local w          = widths[j] or widths[#widths]
                                        local offset_new = 0.5 * (w + win_conf.width)
                                        offset           = idx_offset > 0
                                            and offset + offset_new + border_width
                                            or offset - offset_new
                                end
                                win_conf.relative = "editor"
                                win_conf.height   = idx_offset == 0 and height or height
                                win_conf.row      = math.floor (0.5 * (o.lines - win_conf.height))
                                win_conf.col      = math.floor (0.5 * (o.columns - win_conf.width - win_conf.width) +
                                        offset)
                                api.nvim_win_set_config (args.data.win_id, win_conf)
                        end
                end
        end
end

local User = auq "User"
User { -- MARKS
        pattern  = "MiniFilesExplorerOpen",
        callback = function()
                require "utils.misc".addBackdrop ("User", "MiniFilesExplorerClose")
                fn.confirm = function() ---@diagnostic disable-line: duplicate-set-field
                        vim.notify ("confirmed", levels.WARN)
                        return 1
                end
                setMark "n" (fn.stdpath "config") "Config"
                setMark "w" (fn.getcwd) "Working directory"
                setMark "t" (fn.stdpath "data".."/mini.files/trash") "Trash directory"
                setMark "l" (fn.stdpath "data".."/lazy") "Lazy directory"
                setMark "h" (fn.expand "~/.config/hypr") "Hypr directory"
                setMark "h" "~" "Home directory"
                setMark "~" "~" "Home directory"
        end }
User { -- BORDER
        pattern  = "MiniFilesWindowOpen",
        callback = function(ctx)
                local win_id = ctx.data.win_id
                local config = api.nvim_win_get_config (ctx.data.win_id)
                config.border = case (border_width) {
                        [0] = Border.Default.None,
                        _   = Border.Default.Normal }
                api.nvim_win_set_config (win_id, config)
        end }
User { -- LAYOUT
        pattern  = "MiniFilesWindowUpdate",
        callback = function(ctx) layout (ctx) (60) (30) end }
User { -- CONFIRM
        pattern  = "MiniFilesExplorerClose",
        callback = function() fn.confirm = fn.confirm end }
User { -- KEYMAPS
        pattern  = "MiniFilesBufferCreate",
        callback = function(ctx)
                local buf   = ctx.data.buf_id
                local lhs   = "<leader>"
                local split = mapSplit (buf)
                split "<M-s>" "belowright horizontal"
                split "<M-v>" "belowright vertical"
                split "<M-t>" "tab"
                kmq
                { lhs.."~", setCwd, desc = "User: Set cwd", buf = buf }
                    { lhs.."x", uiOpen, desc = "User: OS open", buf = buf }
                    { lhs.."y", yankPath, desc = "User: Yank path", buf = buf }
                    { ".", toggleDotfiles, desc = "User: Toggle hidden files", buf = buf }
                    { "dd", '"_dd', desc = "User: Delete", buf = buf }
                    { "<leader>dd", "dd", desc = "User: Delete", buf = buf }
                    { "<Up>", "<Up>", desc = "User: Move Up", buf = buf }
                    { "<Down>", "<Down>", desc = "User: Move Down", buf = buf }
                    { "<Left>", "<Left>", desc = "User: Move Left", buf = buf }
                    { "<Right>", "<Right>", desc = "User: Move Right", buf = buf }
        end }

local function image()
        local id = vim.ui.img.set (
                vim.fn.readblob "/home/q/Pictures/Screenshots/Screenshot_2026-11-01_02-15-02.png",
                { row = 5, col = 10, width = 40, height = 20, zindex = 50 })
        vim.ui.img.set (id, { row = 8, col = 12 })
        local opts = vim.ui.img.get (id)
        vim.ui.img.del (id)
        vim.ui.img.del (math.huge)
end

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
return {
        "nvim-mini/mini.files",
        keys = { { "<leader>e", open }, { "<leader>E", current }, { "<leader>im", image } },
        opts = {
                content  = { filter = nil, highlight = nil, prefix = prefix, sort = nil },
                mappings = {
                        close       = "q",
                        go_in       = "l",
                        go_out      = "h",
                        go_in_plus  = "L",
                        go_out_plus = "H",
                        mark_goto   = "m",
                        mark_set    = '"',
                        reset       = "<BS>",
                        reveal_cwd  = "@",
                        show_help   = "g?",
                        synchronize = "<LocalLeader>",
                        trim_left   = "<",
                        trim_right  = ">",
                },
                options  = {
                        permanent_delete        = false,
                        use_as_default_explorer = true,
                        lsp_timeout             = 2000,
                },
                windows  = { max_number = 2, preview = true, width_focus = 60, width_preview = 60 },
        },
}
