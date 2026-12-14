local general = vim.api.nvim_create_augroup ("General Autocmds", { clear = true })
---- GENERAL -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

auq "FileType" { -- JSON
        pattern = { "json", "jsonc", "json5" },
        group   = general,
        command = "setlocal conceallevel=0" }
auq "FileType" { -- NOFILE
        pattern  = "*",
        group    = general,
        callback = function(ctx)
                case (vim.bo[ctx.buf].buftype) {
                        nofile = function()
                                vim.opt_local.number         = false
                                vim.opt_local.relativenumber = false
                                vim.opt_local.statuscolumn   = ""
                                vim.opt_local.signcolumn     = "no"
                        end }
        end }
auq "BufEnter" { -- STOP COMMENT
        group    = general,
        callback = function() vim.opt.formatoptions:remove { "c", "r", "o" } end }
auq "VimResized" { -- RESIZE SPLITS
        desc    = "USER: Automatically resize splits",
        group   = general,
        command = "wincmd =" }
auq "FocusGained" { -- CWD
        desc     = "USER: FIX `cwd` being not available when it is deleted outside nvim.",
        group    = general,
        callback = function() if not vim.uv.cwd () then vim.uv.chdir "/" end end }
auq "WinScrolled" { -- SNIPPET
        desc     = "USER: Exit snippet on window scroll",
        group    = general,
        callback = vim.snippet.stop }
auq "BufWritePre" { -- TRAILING WHITESPACE
        desc     = "USER: Remove trailing whitespace",
        group    = general,
        pattern  = "*",
        callback = function() if vim.bo.filetype ~= "markdown" then vim.cmd [[%s/\s\+$//e]] end end }
auq "BufWritePre" { -- CREATE DIR ON SAVE
        desc     = "USER: Create directory when saving a file",
        group    = general,
        pattern  = "*",
        callback = function(ctx)
                if ctx.match:match "^%w%w+:[\\/][\\/]" then return end
                local file = vim.uv.fs_realpath (ctx.match) or ctx.match
                vim.fn.mkdir (vim.fn.fnamemodify (file, ":p:h"), "p")
        end }
auq "TextYankPost" { -- HIGHLIGHT ON YANK
        desc     = "USER: Highlighted Yank",
        group    = general,
        callback = T (vim.hl.hl_op) { higroup = "IncSearch", timeout = 150 } }
auq { "WinEnter", "FileType" } { -- FIX BACKDROP UNDERLINE
        desc     = "USER: FIX underlines for backdrop",
        group    = general,
        callback = function(ctx)
                local ft = ctx.match
                if ctx.event == "WinEnter" or ft == "snacks_input" or ft == "DressingInput" then
                        vim.defer_fn (function()
                                              local change = vim.bo.buftype == "" and "underline" or "none"
                                              vim.cmd.highlight ("@markup.link.url gui="..change)
                                              vim.cmd.highlight ("@markup.link.url.markdown_inline gui="..change)
                                              vim.cmd.highlight ("@string.special.url.comment gui="..change)
                                              vim.cmd.highlight ("@string.special.url.html gui="..change)
                                              vim.cmd.highlight ("Underlined gui="..change)
                                      end, 1)
                end
        end }
auq { "BufWinEnter", "FileType" } { -- BACKDROP
        desc     = "USER: Add backdrop to floating windows",
        group    = general,
        pattern  = vim.g.backdrop_wins,
        callback = require "utils.misc".addBackdrop }
auq { "CursorMoved", "CursorMovedI" } { -- EOLMARK
        desc     = "USER: Put a mark at the end of the line",
        group    = general,
        callback = function(ctx)
                local buf = 0
                if string.find (vim.bo[ctx.buf].buftype, ".+") then return end
                local cur = vim.api.nvim_win_get_cursor (0)
                local ns  = vim.api.nvim_create_namespace "current_line_symbol"
                vim.api.nvim_buf_clear_namespace (buf, ns, 0, -1)
                vim.api.nvim_buf_set_extmark (buf, ns, cur[1] - 1, -1, {
                        virt_text     = { { "󰘌", "Comment" } },
                        virt_text_pos = "eol",
                })
        end }
auq { "BufReadPost", "BufReadPre", "BufWinEnter" } { -- RESTORE CURSOR
        desc     = "USER: Restore cursor position",
        group    = general,
        pattern  = "*",
        callback = function(ctx)
                local mark = vim.api.nvim_buf_get_mark (ctx.buf, '"')
                if mark[1] > 0 and mark[1] <= vim.api.nvim_buf_line_count (ctx.buf) then
                        vim.api.nvim_win_set_cursor (0, mark)
                end
        end }
do -- VIRTUAL EDIT & MODES
        local get = vim.api.nvim_win_get_cursor
        local set = vim.api.nvim_win_set_cursor
        local pos = get (0)
        auq "ModeChanged" {
                group    = general,
                pattern  = "*:*",
                callback = function(ctx)
                        local modes    = vim.split (ctx.match, ":")
                        local old, new = modes[1], modes[2]
                        case (old) {
                                [{ "i", "n", "nt" }] = function() pos = get (0) end }
                        case (new) {
                                i = function() pos = get (0) end,
                                n = T (pcall) (set, 0, pos) }
                        vim.opt.virtualedit = case (vim.fn.mode ()) {
                                [{ "i" }]        = "block",
                                [{ "v", "V" }]   = "none",
                                [{ "n", "\22" }] = "all" }
                end }
end

---- CMDLINE -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
local CmdLineChanged = auq "CmdlineChanged"
CmdLineChanged { -- FUZZY COMPLETION
        pattern  = { ":", "/", "?", "v", "vimgrep" },
        callback = function()
                vim.fn.wildtrigger ()
                optq
                "o"
                    { "wildmode", "noselect:longest" }
                    { "wildoptions", "exacttext,fuzzy,pum" }
        end }
CmdLineChanged { -- QUICKFIX LIVE GREP
        group    = general,
        pattern  = ":",
        callback = function()
                local cmdline = vim.fn.getcmdline ()
                local words   = vim.split (cmdline, " ", { trimempty = true })
                if words[1] == "livegrep" and #words > 1 then
                        vim.cmd ("silent grep! "..vim.fn.escape (words[2], " "))
                        vim.cmd "cwindow"
                end
        end }
CmdLineChanged { -- COLORSCHEME LIVE PREVIEW
        group    = general,
        pattern  = ":",
        callback = function()
                local cmdline = vim.fn.getcmdline ()
                local words   = vim.split (cmdline, " ", { trimempty = true })
                if words[1] == "colorscheme" and #words > 1 then
                        pcall (vim.cmd, "colorscheme "..words[2]) ---@diagnostic disable-line: param-type-mismatch
                end
        end }

---- ATOM ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
do -- REPEAT LAST MOTION
        local key = '"'
        local last
        auq "CmdAtom" {
                callback = function(ctx)
                        local motion = ctx.data.moved or ctx.match == "motion"
                        if motion and not (ctx.data.changed or ctx.data.lhs == key) then
                                last = ctx.data
                        end
                end }
        kmq { key, function()
                vim.schedule (function()
                        if last then vim.api.nvim_feedkeys (last.keys or last.lhs, last.keys and "n" or "m", false) end
                end)
        end }
end

---- `q` and `Esc` -------------------------------------------------------------------------------------------------------------------------------------------------------------------------
auq "FileType" {
        desc     = "USER: Quit windows with both `Esc` and `q`",
        group    = general,
        pattern  = {
                "gitcommit",
                "pager",
                "nvim-undotree",
                "checkhealth",
                "lazy",
                "lspinfo",
                "man",
                "nofile",
                "notify",
                "PlenaryTestPopup",
                "spectre_panel",
                "startuptime",
        },
        callback = function(ctx) kmq { "<Esc>", "<cmd>q<CR>", buf = ctx.buf, silent = true, nowait = true } end }

---- AUTO-CLOSE DELETED BUFFERS ------------------------------------------------------------------------------------------------------------------------------------------------------------
auq "FocusGained" {
        desc     = "USER: Close all non-existing buffers on `FocusGained`.",
        callback = function()
                local all    = vim.fn.getbufinfo { buflisted = 1 }
                local closed = vim.iter (all)
                    :fold ({}, function(acc, buf)
                            if not vim.api.nvim_buf_is_valid (buf.bufnr) then return acc end
                            local still_exists   = vim.uv.fs_stat (buf.name) ~= nil
                            local special_buffer = vim.bo[buf.bufnr].buftype ~= ""
                            local new_buffer     = buf.name == ""
                            if still_exists or special_buffer or new_buffer then return acc end
                            table.insert (acc, vim.fs.basename (buf.name))
                            vim.api.nvim_buf_delete (buf.bufnr, { force = false })
                            return acc
                    end)
                if #closed == 0 then return end
                local notify = T (vim.notify)
                case (#closed) {
                        [1] = notify (closed[1], nil, { title = "Buffer closed" }),
                        _   = notify ("- "..table.concat (closed, "\n- "), nil, { title = "Buffers closed" }),
                }
                vim.schedule (function()
                        if vim.api.nvim_buf_get_name (0) ~= "" then return end
                        for _, file in ipairs (vim.v.oldfiles) do
                                if vim.uv.fs_stat (file) and vim.fs.basename (file) ~= "COMMIT_EDITMSG" then
                                        return vim.cmd.edit (file)
                                end
                        end
                end)
        end }

---- AUTO-NOHL & INLINE SEARCH COUNT -------------------------------------------------------------------------------------------------------------------------------------------------------
do
        local prev_key
        local config = { scrollbarWidth = 3, ignoredPrevNormalModeKeys = { "g", vim.g.mapleader } }
        ---@param mode? "clear"
        local function searchCountIndicator(mode)
                local count_ns = vim.api.nvim_create_namespace "searchCounter"
                vim.api.nvim_buf_clear_namespace (0, count_ns, 0, -1)
                if mode == "clear" then return end
                local row   = vim.api.nvim_win_get_cursor (0)[1]
                local count = vim.fn.searchcount ()
                if vim.tbl_isempty (count) or count.total == 0 then return end
                local text           = (" %d/%d "):format (count.current, count.total)
                local line           = vim.api.nvim_get_current_line ():gsub ("\t", (" "):rep (vim.bo.shiftwidth))
                local signcolumn     = tonumber (vim.wo.signcolumn:match "%d+" or "0") * 2
                local viewport_width = vim.api.nvim_win_get_width (0) - signcolumn - config.scrollbarWidth
                local line_full      = #line + #text > viewport_width
                local margin         = { line_full and (" "):rep (config.scrollbarWidth) or "" }
                vim.api.nvim_buf_set_extmark (0, count_ns, row - 1, 0, {
                        virt_text     = { { text, "CurSearch" }, margin },
                        virt_text_pos = line_full and "right_align" or "eol",
                        priority      = 4000,
                })
        end
        vim.on_key (function(key, typed)
                            local ignore = vim.tbl_contains (config.ignoredPrevNormalModeKeys, prev_key)
                            prev_key     = typed
                            if ignore then return end
                            key                     = vim.fn.keytrans (key)
                            local is_cmdline_search = vim.fn.getcmdtype ():find "[/?]" ~= nil
                            local is_normal_mode    = vim.api.nvim_get_mode ().mode == "n"
                            local search_started    = (key == "/" or key == "?") and is_normal_mode
                            local search_confirmed  = (key == "<CR>" and is_cmdline_search)
                            local search_cancelled  = (key == "<Esc>" and is_cmdline_search)
                            if not (search_started or search_confirmed or search_cancelled or is_normal_mode) then return end
                            local search_movement = vim.tbl_contains ({ "n", "N", "*", "#" }, key)
                            if search_cancelled or (not search_movement and not search_confirmed) then
                                    vim.opt.hlsearch = false
                                    searchCountIndicator "clear"
                                    return
                            end
                            if search_movement or search_confirmed or search_started then
                                    vim.opt.hlsearch = true
                                    vim.defer_fn (searchCountIndicator, 1)
                            end
                    end, vim.api.nvim_create_namespace "autoNohlAndSearchCount")
end
