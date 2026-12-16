require "snacks"

hlq "Snacks"
{ "Picker", "Normal" }
    { "PickerCol", "SnacksPickerRow" }
    { "PickerDir", "Comment" }
    { "PickerBorder", "Border" }
    { "PickerPrompt", "Special" }
    { "PickerBoxBorder", "Border" }
    { "PickerMatch", "PmenuMatch" }
    { "PickerListBorder", "Border" }
    { "PickerInputBorder", "Border" }
    { "PickerPreviewBorder", "Border" }
    { "PickerCursorLine", "PmenuSel" }
    { "PickerListCursorLine", "PmenuSel" }
    { "PickerPathIgnored", "Directory" }
    { "PickerPathHidden", "Directory" }
    { "InputPrompt", "Special" }
    { "InputTitle", "Special" }

local picker = {
        prompt     = " > ",
        ui_select  = false,
        hidden     = true,
        ignored    = true,
        formats    = { file = { filename_only = true } },
        layout     = { preset = "dropdown" },
        win        = {
                preview = { ["<M-p>"] = { "toggle_preview", mode = { "i", "n" } } },
                list    = { ["<M-p>"] = { "toggle_preview", mode = { "i", "n" } } },
                input   = {
                        keys = {
                                ["<a-s>"] = { "flash", mode = { "n", "i" } },
                                ["s"]     = { "flash" },
                                ["<Esc>"] = { "close", mode = { "i", "n" } },
                                ["h"]     = { "toggle_hidden", mode = { "n" } },
                                ["l"]     = { "confirm", mode = { "n" } },
                                ["J"]     = { "preview_scroll_down", mode = { "i", "n" } },
                                ["K"]     = { "preview_scroll_up", mode = { "i", "n" } },
                                ["H"]     = { "preview_scroll_left", mode = { "i", "n" } },
                                ["L"]     = { "preview_scroll_right", mode = { "i", "n" } },
                                ["<M-p>"] = { "toggle_preview", mode = { "i", "n" } },
                        },
                },
        },
        sources    = {
                files      = {
                        cmd     = "rg",
                        follow  = true,
                        args    = {
                                "--files",
                                "--sortr=modified",
                                "--no-config",
                                ("--ignore-file="..vim.env.HOME.."/.config/ripgrep/ignore"),
                        },
                        hidden  = true,
                        matcher = { frecency = true },
                        win     = { input = { keys = { [":"] = { "complete_and_add_colon", mode = "i" } } } },
                        confirm = function(picker, item, action)
                                local abs_path       = Snacks.picker.util.path (item) or ""
                                local symlink_target = vim.uv.fs_readlink (abs_path)
                                if symlink_target then
                                        local link_dir = vim.fs.dirname (item._path)
                                        local original = vim.fs.normalize (link_dir.."/"..symlink_target)
                                        assert (vim.uv.fs_stat (original), "file does not exist: "..original)
                                        item._path = original
                                end
                                local binary_ext = { "pdf", "png", "webp", "docx" }
                                local ext        = abs_path:match ".+%.([^.]+)$" or ""
                                if vim.tbl_contains (binary_ext, ext) then
                                        vim.ui.open (abs_path)
                                        picker:close ()
                                        return
                                end
                                Snacks.picker.actions.confirm (picker, item, action)
                        end,
                        actions = {
                                complete_and_add_colon = function(picker)
                                        local query = vim.api.nvim_get_current_line ()
                                        local file  = picker:current ().file
                                        if not file or query:find ":" then
                                                return vim.fn.feedkeys (":", "n")
                                        end
                                        vim.api.nvim_set_current_line (file..":")
                                        vim.cmd.startinsert { bang = true }
                                end,
                        },
                },
                help       = {
                        confirm = function(picker)
                                picker:action "help"
                                vim.cmd.only ()
                        end,
                },
                keymaps    = {
                        confirm = function(picker, item)
                                if not item.file then return end
                                picker:close ()
                                local lnum = item.pos[1]
                                vim.cmd (("edit +%d %s"):format (lnum, item.file))
                        end,
                },
                highlights = {
                        confirm = function(picker, item)
                                vim.fn.setreg ("+",           item.hl_group)
                                Snacks.notify (item.hl_group, { title = "Copied" })
                                picker:close ()
                        end,
                },
        },
        icons      = {
                Diagnostics = Icon.Diagnostics,
                kinds       = Icon.Kinds,
                tree        = { vertical = " ", middle = " ", last = " " },
                files       = { enabled = true, dir = Icon.Kinds.Folder, dir_open = Icon.Misc.folderOpen, file = Icon.Kinds.File },
                ui          = { selected = Icon.Diagnostics.HINT.." ", unselected = "" },
                git         = {
                        added     = Icon.Git.Added,
                        deleted   = Icon.Git.Deleted,
                        modified  = Icon.Git.Modified,
                        enabled   = true,
                        commit    = "󰜘 ",
                        staged    = "●",
                        ignored   = " ",
                        renamed   = "",
                        unmerged  = " ",
                        untracked = "?",
                },
        },
        actions    = {
                flash         = function(picker)
                        local ok = pcall (require, "flash")
                        if not ok then return end
                        require "flash".jump {
                                pattern = "^",
                                label   = { after = { 0, 0 } },
                                search  = { mode = "search", exclude = { function(win)
                                        return vim.bo[vim.api.nvim_win_get_buf (win)].filetype ~= "snacks_picker_list"
                                end } },
                                action  = function(match)
                                        local idx = picker.list:row2idx (match.pos[1])
                                        picker.list:_move (idx, true, true)
                                end,
                        }
                end,
                qflist_and_go = function(picker, _item, _action)
                        local query = vim.api.nvim_get_current_line ()
                        local title = picker.title..(query and ": "..query or "")
                        picker:action "qflist"
                        vim.fn.setqflist ({}, "a", { title = title })
                        vim.cmd.cclose ()
                        vim.cmd "silent cfirst"
                        vim.cmd.normal { "zv", bang = true }
                        vim.api.nvim_exec_autocmds ("QuickFixCmdPost", {})
                end,
        },
        layouts    = {
                dropdown = {
                        layout = {
                                backdrop = true,
                                width    = 0.7,
                                height   = 0.7,
                                border   = Border.Default.None,
                                box      = "vertical",
                                {
                                        box       = "vertical",
                                        border    = Border.Default.None,
                                        title     = "",
                                        title_pos = "center",
                                        { win = "input", border = Border.Plain.Top,  height = 1 },
                                        { win = "list",  border = Border.Plain.NoTop },
                                },
                        },
                },
        },
        formatters = { file = { filename_list = true } },
}

return {
        "folke/snacks.nvim",
        init = function()
                local pick = T (function(_) return Snacks.picker[_] () end)
                submap "n" "<leader><leader>" "USER: picker" {
                        { "f",        pick "files",              desc = "File Picker",             oneshot = true },
                        { "b",        pick "buffers",            desc = "Buffer Picker",           oneshot = true },
                        { "k",        pick "keymaps",            desc = "Keymap (global)",         oneshot = true },
                        { "h",        pick "highlights",         desc = "Highlight Picker",        oneshot = true },
                        { "d",        pick "diagnostics_buffer", desc = "Show Buffer Diagnostics", oneshot = true },
                        { "D",        pick "diagnostics",        desc = "Show Workspace Symbols",  oneshot = true },
                        { "w",        pick "grep",               desc = "Grep Picker",             oneshot = true },
                        { "W",        pick "grep_buffers",       desc = "Grep Buffers",            oneshot = true },
                        { "<C-W>",    pick "grep_word",          desc = "Grep Word",               oneshot = true },
                        { "<leader>", pick "pickers",            desc = "Show Workspace Symbols",  oneshot = true, nowait = true } }
        end,
        opts = {
                quickfile = { enabled = true },
                lazygit   = { enabled = true },
                input     = { enabled = true, icon = "" },
                picker    = picker,
                profiler  = {
                        autocmds = true,
                        startup  = { event = "CmdlineLeave" },
                        globals  = {},
                },
                win       = {
                        border = Border.Default.Normal,
                        wo     = {
                                signcolumn     = "no",
                                statuscolumn   = " ",
                                winbar         = "",
                                number         = false,
                                relativenumber = false,
                                cursorcolumn   = false,
                        },
                },
                styles    = {
                        input                = {
                                backdrop  = true,
                                border    = Border.Default.Normal,
                                row       = math.ceil (vim.o.lines / 10),
                                b         = { completion = true },
                                width     = 100,
                                title_pos = "left",
                                wo        = {
                                        cursorline   = false,
                                        winhighlight =
                                        "NormalFloat:SnacksInputNormal,FloatBorder:SnacksInputBorder,FloatTitle:SnacksInputTitle",
                                },
                        },
                        blame_line           = {
                                backdrop = true,
                                width    = 0.6,
                                height   = 0.6,
                                border   = Border.Default.Normal,
                                title    = "Git blame ",
                        },
                        notification_history = {
                                border   = Border.Default.Normal,
                                height   = 0.9,
                                width    = 0.9,
                                title    = "",
                                titlepos = "left",
                                fg       = "markdown",
                                bo       = { filetype = "Snacks.notif_history", modifiable = false },
                                wo       = { winhighlight = "Normal:SnacksNotifierHistory,FloatBorder:SnacksNotifierHistoryBorder" },
                        },
                },
        },
}
