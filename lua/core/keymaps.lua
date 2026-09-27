local b      = vim.b
local bo     = vim.bo
local fn     = vim.fn
local ui     = vim.ui
local api    = vim.api
local cmd    = vim.cmd
local lsp    = vim.lsp
local ts     = vim.treesitter
local diag   = vim.diagnostic
local levels = vim.log.levels
local iter   = vim.iter

local c  = "c"
local i  = "i"
local o  = "o"
local x  = "x"
local nx = { "n", "x" }
local ni = { "n", "i" }

local mc   = require "functions.cursed"
local com  = require "functions.comment"
local mag  = require "functions.magnet"
local eval = require "functions.inspect-and-eval"
local nano = require "functions.nano-plugins"

local p = require "utils.functional".predicates
local L = require "utils.functional".matching.eval

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

kq -- META
""
    { "ZZ", function() cmd "qa" end, desc = "Quit" }
    { "ZR", "<cmd>restart!<CR>", desc = "Restart" }
    { "<C-s>", cmd.write, desc = "Save File" }
    { "<LocalLeader>k", "<cmd>help!<CR>", desc = "Help", mode = nx }
    { "<leader>S", nano.teleSend "file", desc = "Send file via Telegram" }
    { "<leader>S", nano.teleSend "text", desc = "Send selected text Telegram", mode = x }

kq -- MOTIONS
""
    { "_", "0" }
    { "j", "gj", mode = nx }
    { "k", "gk", mode = nx }
    { "<C-a>", function()
            local node = vim.treesitter.get_node()
            if node ~= nil then
                    local row, col = node:end_()
                    pcall(vim.api.nvim_win_set_cursor, 0, { row + 1, col })
            end
    end, desc = "jump to end of current treesitter node", mode = i }

kq -- SEARCH
""
    { "\\", "<Esc>/\\%V", desc = "Search in sel", mode = x }
    { "<esc>", "<cmd>nohlsearch<cr><esc>", desc = "Escape and Clear hlsearch", mode = ni, silent = true, unique = false }

kq -- UNDO
""
    { "u", "<cmd>silent undo<CR>", desc = "Silent undo" }
    { "U", "<cmd>silent redo<CR>", desc = "Silent redo" }
    { "<LocalLeader>u", ":earlier ", desc = "Undo to earlier" }
    { "<LocalLeader>U", function() cmd.later(vim.o.undolevels) end, desc = "Redo all" }
    { "<leader>u", function() -- UNDO TREE
            if not package.loaded["undotree"] then
                    cmd.packadd "nvim.undotree"
            end
            require "undotree".open()
    end, desc = "Undo Tree" }

kq -- EDITING
""
    { "<", nano.toggleWordCasing, desc = "Toggle lower/Title case" }
    { ">", nano.camelSnakeToggle, desc = "Toggle camelCase and snake_case" }
    { "<C-w>", nano.smartDuplicate, desc = "Duplicate line", nowait = true }
    { "M", "<cmd>. move +1<CR>kJ", desc = "Merge line down" }
    { "S", "v$hP", desc = "Substitute to EOL" }
    { "~", "v~", desc = "Toggle char case (w/o moving)" }
    { "m", "J", desc = "Merge line up" }
    { "z.", "1z=", desc = "Fix spelling" }
    { "<C-Space>", '*N"_cgn', desc = "Repeatable edit (cword)", silent = true }
    { "zl", function() -- SPELL SUGGESTIONS
            local suggestions = fn.spellsuggest(fn.expand "<cword>")
            suggestions       = vim.list_slice(suggestions, 1, 9)
            ui.select(suggestions, { prompt = "Spelling suggestions" }, function(selection)
                    if not selection then return end
                    cmd.normal { '"_ciw' .. selection, bang = true }
            end)
    end, desc = "Spell suggestions" }
    { "<C-Space>", function() -- REPEATABLE SELECTION EDIT,
            assert(fn.mode() == "v", "Only visual (character) mode.")
            local selection = fn.getregion(fn.getpos ".", fn.getpos "v")
            fn.setreg("/", "\\V" .. fn.escape(selection[1], [[/\]]))
            return '<Esc>"_cgn'
    end, desc = "Repeatable edit (selection)", mode = x, expr = true }

kq "" { "X", function() -- DELETE AT EOL
        api.nvim_set_current_line(api.nvim_get_current_line():sub(1, -2))
end, desc = "Delete char at EoL" }

iter { "(", ")", "[", "]", "{", "}", '"', "'", ",", ".", ";", ":", "\\", "?", "_" } -- APPEND TO EOL
    :each(function(_)
            keymapq { "<leader>" .. vim.trim(_), function()
                    api.nvim_set_current_line(api.nvim_get_current_line() .. _)
            end }
    end)

kq "" { "<M-t>", function() -- TEMPLATE STRING
        require "functions.auto-template-str".insertTemplateStr()
end, desc = "Insert template string", mode = i }

kq -- INLINE CODE
""
    { "<M-`>", [[wBi`<Esc>ea`<Esc>b]], desc = "Inline Code cword" }
    { "<M-`>", "<Esc>`<i`<Esc>`>la`<Esc>", desc = "Inline Code selection", mode = x }
    { "<M-`>", "``<Left>", desc = "Inline Code", mode = i }

kq -- BLANK
""
    { "+", "[<Space>", desc = "blank above", remap = true }
    { "-", "]<Space>", desc = "blank below", remap = true }

kq -- REGISTERS
""
    { "x", '"_x', mode = nx }
    { "c", '"_c', mode = nx }
    { "C", '"_C' }
    { "p", "P", mode = x }
    { "p", "]p", desc = "Paste & indent" }
    { "dd", function() -- DONT SAVE EMPTY LINES
            local line_empty = vim.trim(api.nvim_get_current_line())
            return line_empty == "" and '"_dd' or "dd"
    end, expr = true }

kq -- YANK
""
    { "<C-y>", "<cmd>%y<CR>", desc = "Yank all", silent = true }
    { "y", function() -- STICKY
            b.preYankCursor = api.nvim_win_get_cursor(0)
            return "y"
    end, mode = nx, expr = true }
    { "Y", function() -- STICKY
            b.preYankCursor = api.nvim_win_get_cursor(0)
            return "y$"
    end, expr = true, unique = false }

do -- YANKRING
        kq "" { "<M-p>", '"1p', desc = "Paste from yankring" }
        auq "TextYankPost" {
                desc     = "User: Yankring",
                callback = function()
                        if vim.v.event.operator ~= "y" then return end
                        for a = 9, 1, -1 do
                                fn.setreg(tostring(a), fn.getreg(tostring(a - 1)))
                        end
                end,
        }
end

kq "" { "<C-p>", function() -- STICKY PASTE AT EOL
        local cur_line = api.nvim_get_current_line():gsub("%s*$", "")
        local reg      = vim.trim(fn.getreg "+")
        api.nvim_set_current_line(cur_line .. " " .. reg)
end, desc = "Sticky paste at EoL" }

kq "" { "<C-v>", function() -- PASTE CHARWISE
        local reg = vim.trim(fn.getreg "+":gsub("\n%s*$", "\n"))
        fn.setreg("+", reg, "v")
        return "<C-g>u<C-r><C-o>+"
end, desc = "Paste charwise", mode = i, expr = true }

kq -- TEXTOBJECTS
""
    { "J", "2j", mode = o }
    { "d<Space>", '"_daw', desc = "delete word" }

kq -- COMMENT OPERATOR
""
    { "q", "gc", desc = "Comment operator", mode = nx, remap = true }
    { "qq", "gcc", desc = "Comment line", remap = true }
do -- MULTILINE COMMENT
        kq
        ""
            { "u", "gc", desc = "Multiline comment", mode = o, remap = true }
            { "guu", "guu" }
end
do -- COMMENTS
        kq
        ""
            { "Q", function() com.addComment "eol" end, desc = "Append Comment" }
            { "qo", function() com.addComment "below" end, desc = "Comment Below" }
            { "qO", function() com.addComment "above" end, desc = "Comment Above" }
            { "qe", function() com.commentHr() end, desc = "Horizontal Divider" }
            { "qw", function() com.commentHr "replaceMode" end, desc = "Horizontal Divider + Label" }
            { "qy", function() com.duplicateLineAsComment() end, desc = "Duplicate Line as Comment" }
        com.setupReplaceModeHelpersForComments()
end

kq "" { "i", function() -- INDENT `i`
        return (vim.trim(api.nvim_get_current_line()) == "") and '"_cc' or "i"
end, desc = "indented i on empty line", expr = true }

kq -- VISUAL MODE
""
    { "<M-v>", "v$o", desc = "Select to EOL" }
    { "<C-v>", "ggVG", desc = "Select all" }
    { "<M-v>", "<cmd>normal! ojo<CR>", desc = "Select line above", mode = x }
    { "<M-V>", "<cmd>normal! oko<CR>", desc = "Select line below", mode = x }
    { "v", "<C-v>", desc = "`vv` starts visual block", mode = x }
    { "V", function()
            match(fn.mode()) {
                    V = function() cmd "normal! ojo" end,
                    _ = function() cmd "normal! V" end,
            }
    end, desc = "Repeated `V` selects more lines", mode = x }

kq -- CMDX
""
    { "<M-x>", "<cmd>@:<CR>" }
    { "<leader>r", ":luafile " .. fn.stdpath "config" .. "/" }
    { "<leader>l", ":livegrep " }
    { "<leader>f", ":find " }
    { "<leader>c", function()
            cmd "w"
            if vim.o.makeprg == "" or vim.o.makeprg == "make" then
                    local makeprg = fn.input "makeprg: "
                    api.nvim_set_option_value("makeprg", makeprg, { scope = "global" })
                    cmd "silent make!"
            end
            cmd "silent make!"
    end }
    { "<leader>C", function()
            local makeprg = fn.input "makeprg: "
            api.nvim_set_option_value("makeprg", makeprg, { scope = "global" })
            if makeprg then cmd "silent make!" end
    end }

kq -- CMDLINE
""
    { "<M-left>", "<C-b>", desc = "Goto start of cmdline", mode = c }
    { "<M-right>", "<C-e>", desc = "Goto end of cmdline", mode = c }
    { "<left>", "<Space><BS><Left>", desc = "Cmdline move left", mode = c, unique = true }
    { "<right>", "<Space><BS><Right>", desc = "Cmdline move right", mode = c, unique = true }
    { "<up>", "<C-p>", desc = "Cmdline completion scroll up", mode = c }
    { "<down>", "<C-n>", desc = "Cmdline completion scroll down", mode = c }

kq -- CMD EDIT
""
    { "<C-v>", function() -- PASTE CMDLINE
            fn.setreg("+", vim.trim(fn.getreg "+"))
            return "<C-r>+"
    end, desc = "Cmdline Paste", mode = c, expr = true }
    { "<M-c>", function() -- YANK CMDLINE
            local cmdline = fn.getcmdline
            if cmdline() == "" then return vim.notify("Nothing to copy.", levels.WARN) end
            fn.setreg("+", cmdline())
            vim.notify(cmdline(), nil, { title = "Copied" })
    end, desc = "Yank cmdline", mode = c }
    { "<BS>", function() -- DISABLE BS ON EMPTY CMDLINE
            if fn.getcmdline() ~= "" then return "<BS>" end
    end, desc = "disable <BS> when cmdline is empty", mode = c, expr = true, unique = false }

do -- CMD SPLIT
        local function splti(mode)
                return function()
                        local command   = L(fn.getcmdline)
                        local shell_cmd = command():match "^!%s*(.*)"
                        if shell_cmd then
                                command = L(string.format, "%s terminal %s", mode, shell_cmd)
                        end
                        if not command():match("^%s*" .. vim.pesc(mode) .. "%s+") then
                                command = L(string.format, "%s %s", mode, command())
                        end
                        return "<C-\\>e" .. fn.string(command()) .. "<CR><CR>"
                end
        end

        kq
        ""
            { "<M-CR>", splti "tab", mode = c, expr = true }
            { "<C-l>", splti "vertical", mode = c, expr = true }
            { "<C-j>", splti "horizontal", mode = c, expr = true }
end

kq "" { "<M-Esc>", "<C-\\><C-n>", mode = "t" }
do -- TOGGLE TERMINAL
        local function perc(_) return function(__) return math.floor(vim.o[_] * __ * 0.01) end end
        local function toggle(_, h, w)
                return function()
                        match(bo.buftype) {
                                terminal = function() cmd "bwipeout!" end,
                                _        = function()
                                        local split = match(_) {
                                                [p.lower] = { "new", "height", perc "lines" (h or 50) },
                                                [p.upper] = { "vnew", "width", perc "columns" (w or 50) },
                                        }
                                        cmd(split[1])
                                        cmd "term"
                                        api["nvim_win_set_" .. split[2]](0, split[3])
                                end,
                        }
                end
        end
        iter { "t", "T" }:each(function(_) keymapq { "<leader>" .. _, toggle(_, 30, 40), desc = "Toggle terminal" } end)
end

kq -- MULTICURSOR
""
    { "*", "2q=*1q=" }
    { "#", "2q=#1q=" }
    { "<M-.>", mc.mcAdd(1), desc = "MCursor add below" }
    { "<M-,>", mc.mcAdd(-1), desc = "MCursor add above" }
    { "<M->>", mc.mcDel(1), desc = "MCursor delete below" }
    { "<M-<>", mc.mcDel(-1), desc = "MCursor delete above" }
    { "<M-m>", "Q*1q=", desc = "MCursor next match", mode = nx }
    { "<M-M>", "Q#1q=", desc = "MCursor prev match", mode = nx }
    { "<LocalLeader><LocalLeader>", "q=", desc = "MCursor toggle follow mode", mode = nx, unique = false }
    { "<C-q>", "Q", desc = "MCursor toggle", mode = nx }
    { "<C-g>", "g<C-A>", desc = "MCursor numbers" }
    { "<C-c>", mc.mcClear, mode = nx }

kq -- INSPECT
""
    { "<leader>ii", "<cmd>Inspect<CR>", desc = "Inspect at cursor" }
    { "<leader>it", ts.inspect_tree, desc = "TS tree" }
    { "<leader>iq", ts.query.edit, desc = "TS query" }
    { "<leader>in", eval.nodeAtCursor, desc = "Node at cursor" }
    { "<leader>ia", eval.inspectNodeAncestors, desc = "Node ancestors" }
    { "<leader>iL", function() cmd.edit(lsp.log.get_filename()) end, desc = "LSP log" }
    { "<leader>il", eval.lspCapabilities, desc = "LSP capabilities" }
    { "<leader>ib", eval.bufferInfo, desc = "Buffer info" }
    { "<leader><leader>x", eval.runFile, desc = "Run file" }
    { "<leader>ye", function() -- YANK LAST EX COMMAND
            local command    = vim.trim(fn.getreg ":")
            local last_excmd = command:gsub("^lua ", ""):gsub("^= ?", "")
            if last_excmd == "" then return vim.notify("Nothing to copy", levels.TRACE) end
            local syntax = vim.startswith(command, "lua") and "lua" or "vim"
            vim.notify(last_excmd, nil, { ft = syntax })
            fn.setreg("+", last_excmd)
    end, desc = "Yank last ex-cmd" }

kq -- EVAL
""
    { "<leader>ie", eval.evalNvimLua, desc = "Eval" }
    { "<CR>", eval.evalNvimLua, desc = "Eval", mode = x, ft = "lua" }
    { "<leader>id", function() -- NEXT DIAGNOSTIC
            vim.notify(vim.inspect(diag.get_next()), nil, { ft = "lua" })
    end, desc = "Next diagnostic" }
    { "<leader>iE", function() -- EVAL LUA EXPRESSION
            local selection = fn.mode() == "n" and "" or fn.getregion(fn.getpos ".", fn.getpos "v")[1]
            return ":lua  = " .. selection
    end, desc = "Eval lua expr", mode = nx, expr = true }

kq -- WINDOW
""
    { "<M-Space>", "<C-w>w", desc = "Cycle windows" }
    { "<M-W>", "<cmd>only<CR>", desc = "Close other windows" }
    { "<M-n>", "<cmd>vertical split #<CR>", desc = "Split altfile" }
    { "<C-n>", "<cmd>messages<CR>", desc = "Open messages window/pager" }

    { "<C-up>", "<C-w>3-", desc = "Resize Up" }
    { "<C-down>", "<C-w>3+", desc = "Resize Down" }
    { "<C-left>", "<C-w>3<", desc = "Resize Left" }
    { "<C-right>", "<C-w>3>", desc = "Resize Right" }

    { "<C-k>", "<C-w>k", desc = "Jump Up" }
    { "<C-j>", "<C-w>j", desc = "Jump Down" }
    { "<C-h>", "<C-w>h", desc = "Jump Left" }
    { "<C-l>", "<C-w>l", desc = "Jump Right", unique = false }

kq -- BUFFER
""
    { "&", "<C-^>", desc = "Toggle buffer", unique = false }
    { "<M-r>", cmd.edit, desc = "Reload buffer" }
    { "<M-b>", mag.gotoAltFile, desc = "Alt file" }
    { "<M-B>", mag.gotoMostChangedFile, desc = "Most changed file" }
    { "<M-w>", function() -- DELETE WINDOW/BUFFER
            cmd "silent! update"
            if bo.buftype == "terminal" then
                    cmd "bwipeout!"
                    return
            end
            if pcall(cmd.close) then return end
            local buf_cnt = fn.getbufinfo { buflisted = 1 }
            if #buf_cnt == 1 then
                    return vim.notify("Only one buffer open", levels.WARN)
            end
            cmd "bdelete"
    end, desc = "Close window/buffer" }
    { "H", function() -- PREVIOUS BUFFER
            if bo.buftype ~= "" then return end
            cmd.bprevious()
    end, desc = "Prev Buffer" }
    { "L", function() -- NEXT BUFFER
            if bo.buftype ~= "" then return end
            cmd.bnext()
    end, desc = "Next Buffer" }

do -- MACROS
        local reg  = "r"
        local rec  = "0"
        local edit = "7"
        local play = "9"
        kq
        ""
            { rec, nano.startOrStopRecording(rec, reg), desc = "Start/stop recording" }
            { play, nano.playRecording(reg), desc = "Play recording" }
            { edit, nano.editMacro(reg), desc = "Edit macro" }
end

kq -- REFACTORING
""
    { "<LocalLeader>w", ":%s///g<left><left><left>", desc = "Substitute" }
    { "<LocalLeader>w", ":s///g<left><left><left>", desc = "Substitute", mode = x }
    { "<leader>fd", ":global //d<Left><Left>", desc = "delete matching lines" }
    { "<LocalLeader>n", lsp.buf.rename, desc = "LSP rename" }
    { "<LocalLeader>m", nano.camelSnakeLspRename, desc = "LSP rename: camel/snake" }

kq -- TOGGLE
""
    { "<leader>oc", Toggle.concealLvl, desc = "Toggle Conceal" }
    { "<leader>o<leader>", Toggle.all, desc = "Toggle UI" }
