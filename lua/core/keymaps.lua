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

local com  = require "functions.comment"
local mag  = require "functions.magnet"
local eval = require "functions.inspect-and-eval"
local nano = require "functions.nano-plugins"
local term = require "functions.terminal"

local q = require "utils.luq".Matching.Patterns
local L = require "utils.luq".Applicators.eval

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

kmq -- META
{ "<C-s>", cmd.write, desc = "Save File" }
    { "ZZ", term.exit "quit", desc = "Quit" }
    { "ZR", term.exit "restart!", desc = "Restart" }
    { "ZQ", "<cmd>qall<CR>", desc = "Quit" }
    { "<LocalLeader>k", "<cmd>help!<CR>", desc = "Help", mode = nx }
    { "<leader>S", nano.teleSend "file", desc = "Send file via Telegram" }
    { "<leader>S", nano.teleSend "text", desc = "Send selected text Telegram", mode = x }

kmq -- MOTIONS
{ "_", "0" }
    { "j", "gj", mode = nx }
    { "k", "gk", mode = nx }
    { "J", "2j", mode = o }
    { "<C-a>", function()
            local node = vim.treesitter.get_node ()
            if node ~= nil then
                    local row, col = node:end_ ()
                    pcall (api.nvim_win_set_cursor, 0, { row + 1, col })
            end
    end, desc = "jump to end of current treesitter node", mode = i }

kmq -- SEARCH
{ "\\", "<Esc>/\\%V", desc = "Search in sel", mode = x }
    { "<esc>", "<cmd>nohlsearch<cr><esc>", desc = "Escape and Clear hlsearch", mode = ni, silent = true, unique = false }

kmq -- UNDO
{ "u", "<cmd>silent undo<CR>", desc = "Silent undo" }
    { "U", "<cmd>silent redo<CR>", desc = "Silent redo" }
    { "<LocalLeader>u", ":earlier ", desc = "Undo to earlier" }
    { "<LocalLeader>U", function() cmd.later (vim.o.undolevels) end, desc = "Redo all" }
    { "<leader>u", function() -- UNDO TREE
            if not package.loaded["undotree"] then
                    cmd.packadd "nvim.undotree"
            end
            require "undotree".open ()
    end, desc = "Undo Tree" }

kmq -- SUBSTITUTE
{ "S", "v$hP", desc = "Substitute to EOL" }
    { "sg", '<cmd>noau normal! ggVG"_dP<CR>', desc = "Substitute buffer" }
    { "sh", 'vi%"_dP', desc = "Substitute word" }
    { "sH", 'va%"_dP', desc = "Substitute word" }
    { "sw", '<cmd>noau normal! viw"_dPb<CR>', desc = "Substitute word" }
    { "sW", '<cmd>noau normal! viW"_dPb<CR>', desc = "Substitute WORD" }
    { "sb", '<cmd>noau normal! vib"_dP<CR>', desc = "Substitute in parens" }
    { "sB", '<cmd>noau normal! vab"_dP<CR>', desc = "Substitute around parens" }
    { "sr", '<cmd>noau normal! vir"_dP<CR>', desc = "Substitute in brackets" }
    { "sR", '<cmd>noau normal! var"_dP<CR>', desc = "Substitute around brackets" }
    { "sc", '<cmd>noau normal! vic"_dP<CR>', desc = "Substitute in braces" }
    { "sC", '<cmd>noau normal! vac"_dP<CR>', desc = "Substitute around braces" }
    { "sq", '<cmd>noau normal! vi""_dP<CR>', desc = "Substitute in quotes", unique = false }
    { "sQ", '<cmd>noau normal! va""_dP<CR>', desc = "Substitute around quotes", unique = false }
    { "sp", '<cmd>noau normal! vip"_dP<CR>', desc = "Substitute inner paragraph" }
    { "sP", '<cmd>noau normal! vap"_dP<CR>', desc = "Substitute outer paragraph" }

-- { "sh", "vi%P", desc = "Substitute word" }
-- { "sH", "va%P", desc = "Substitute word" }
-- { "sw", "viwP", desc = "Substitute word" }
-- { "sW", "viWP", desc = "Substitute WORD" }
-- { "sb", "vibP", desc = "Substitute in parens" }
-- { "sB", "vabP", desc = "Substitute around parens" }
-- { "sr", "virP", desc = "Substitute in brackets" }
-- { "sR", "varP", desc = "Substitute around brackets" }
-- { "sc", "vicP", desc = "Substitute in braces" }
-- { "sC", "vacP", desc = "Substitute around braces" }
-- { "sq", "viqP", desc = "Substitute in quotes" }
-- { "sQ", "vaqP", desc = "Substitute around quotes" }
-- { "sp", "vipP", desc = "Substitute inner paragraph" }
-- { "sP", "vapP", desc = "Substitute outer paragraph" }

kmq -- EDITING
{ "<", nano.toggleWordCasing, desc = "Toggle lower/Title case" }
    { ">", nano.camelSnakeToggle, desc = "Toggle camelCase and snake_case" }
    { "<C-w>", nano.smartDuplicate, desc = "Duplicate line", nowait = true }
    { "M", "<cmd>. move +1<CR>kJ", desc = "Merge line down" }
    { "+", "[<Space>", desc = "blank above", remap = true }
    { "-", "]<Space>", desc = "blank below", remap = true }
    { "~", "v~", desc = "Toggle char case (w/o moving)" }
    { "m", "J", desc = "Merge line up" }
    { "z.", "1z=", desc = "Fix spelling" }
    { "<C-Space>", '*N"_cgn', desc = "Repeatable edit (cword)", silent = true }
    { "X", function() -- DELETE AT EOL
            api.nvim_set_current_line (api.nvim_get_current_line ():sub (1, -2))
    end, desc = "Delete char at EoL" }
    { "zl", function() -- SPELL SUGGESTIONS
            local suggestions = fn.spellsuggest (fn.expand "<cword>")
            suggestions       = vim.list_slice (suggestions, 1, 9)
            ui.select (suggestions, { prompt = "Spelling suggestions" }, function(selection)
                    if not selection then return end
                    cmd.normal { '"_ciw'..selection, bang = true }
            end)
    end, desc = "Spell suggestions" }
    { "<C-Space>", function() -- REPEATABLE SELECTION EDIT,
            assert (fn.mode () == "v", "Only visual (character) mode.")
            local selection = fn.getregion (fn.getpos ".", fn.getpos "v")
            fn.setreg ("/", "\\V"..fn.escape (selection[1], [[/\]]))
            return '<Esc>"_cgn'
    end, desc = "Repeatable edit (selection)", mode = x, expr = true }

iter { "(", ")", "[", "]", "{", "}", '"', "'", ",", ".", ";", ":", "\\", "?", "_" } -- APPEND TO EOL
    :each (function(_)
            kmq { "<leader>"..vim.trim (_), function()
                    api.nvim_set_current_line (api.nvim_get_current_line ().._)
            end }
    end)

kmq -- TEMPLATE STRING
{ "<M-t>", function()
        require "functions.auto-template-str".insertTemplateStr ()
end, desc = "Insert template string", mode = i }

kmq -- INLINE CODE
{ "<M-`>", [[wBi`<Esc>ea`<Esc>b]], desc = "Inline Code cword" }
    { "<M-`>", "<Esc>`<i`<Esc>`>la`<Esc>", desc = "Inline Code selection", mode = x }
    { "<M-`>", "``<Left>", desc = "Inline Code", mode = i }

kmq -- REGISTERS
{ "x", '"_x', mode = nx }
    { "c", '"_c', mode = nx }
    { "C", '"_C' }
    { "p", "P", mode = x }
    { "p", "]p", desc = "Paste & indent" }
    { "dd", function() -- DONT SAVE EMPTY LINES
            local line_empty = vim.trim (api.nvim_get_current_line ())
            return line_empty == "" and '"_dd' or "dd"
    end, expr = true }

kmq -- YANK
{ "<C-y>", "<cmd>%y<CR>", desc = "Yank all", silent = true }
    { "y", function() -- STICKY
            b.preYankCursor = api.nvim_win_get_cursor (0)
            return "y"
    end, mode = nx, expr = true }
    { "Y", function() -- STICKY
            b.preYankCursor = api.nvim_win_get_cursor (0)
            return "y$"
    end, expr = true, unique = false }

do -- YANKRING
        kmq { "<M-p>", '"1p', desc = "Paste from yankring" }
        auq "TextYankPost" {
                desc     = "User: Yankring",
                callback = function()
                        if vim.v.event.operator ~= "y" then return end
                        for a = 9, 1, -1 do
                                fn.setreg (tostring (a), fn.getreg (tostring (a - 1)))
                        end
                end,
        }
end

kmq -- STICKY PASTE AT EOL
{ "<C-p>", function()
        local cur_line = api.nvim_get_current_line ():gsub ("%s*$", "")
        local reg      = vim.trim (fn.getreg "+")
        api.nvim_set_current_line (cur_line.." "..reg)
end, desc = "Sticky paste at EoL" }

kmq -- PASTE CHARWISE
{ "<C-v>", function()
        local reg = vim.trim (fn.getreg "+":gsub ("\n%s*$", "\n"))
        fn.setreg ("+", reg, "v")
        return "<C-g>u<C-r><C-o>+"
end, desc = "Paste charwise", mode = i, expr = true }

kmq -- COMMENT OPERATOR
{ "q", "gc", desc = "Comment operator", mode = nx, remap = true }
    { "qq", "gcc", desc = "Comment line", remap = true }
do -- MULTILINE COMMENT
        kmq
        { "guu", "guu" }
            { "u", "gc", desc = "Multiline comment", mode = o, remap = true }
end
do -- COMMENTS
        kmq
        { "q$", function() com.addComment "eol" end, desc = "Append Comment" }
            { "qo", function() com.addComment "below" end, desc = "Comment Below" }
            { "qO", function() com.addComment "above" end, desc = "Comment Above" }
            { "qe", function() com.commentHr () end, desc = "Horizontal Divider" }
            { "qw", function() com.commentHr "replaceMode" end, desc = "Horizontal Divider + Label" }
            { "qy", function() com.duplicateLineAsComment () end, desc = "Duplicate Line as Comment" }
        com.setupReplaceModeHelpersForComments ()
end

kmq -- INDENT `i`
{ "i", function()
        return (vim.trim (api.nvim_get_current_line ()) == "") and '"_cc' or "i"
end, desc = "indented i on empty line", expr = true }

kmq -- VISUAL MODE
{ "<M-v>", "v$o", desc = "Select to EOL" }
    { "<C-v>", "ggVG", desc = "Select all" }
    { "<M-v>", "<cmd>normal! ojo<CR>", desc = "Select line above", mode = x }
    { "<M-V>", "<cmd>normal! oko<CR>", desc = "Select line below", mode = x }
    { "v", "<C-v>", desc = "`vv` starts visual block", mode = x }
    { "V", function()
            cmd ("normal! "..case (fn.mode ()) {
                    V = "ojo",
                    _ = "V",
            })
    end, desc = "Repeated `V` selects more lines", mode = x }

kmq -- CMDLINE
{ "<M-left>", "<C-b>", desc = "Goto start of cmdline", mode = c }
    { "<M-right>", "<C-e>", desc = "Goto end of cmdline", mode = c }
    { "<left>", "<Space><BS><Left>", desc = "Cmdline move left", mode = c, unique = true }
    { "<right>", "<Space><BS><Right>", desc = "Cmdline move right", mode = c, unique = true }
    { "<up>", "<C-p>", desc = "Cmdline completion scroll up", mode = c }
    { "<down>", "<C-n>", desc = "Cmdline completion scroll down", mode = c }
submode "n" "<M-x>" "Ex Commands" { -- CMDX
        { "<M-w>", ":%s///g<left><left><left>" },
        { "<M-w>", ":s///g<left><left><left>",           desc = "Substitute", mode = x },
        { "<M-x>", "<cmd>@:<CR>" },
        { "<M-r>", ":luafile "..fn.stdpath "config".."/" },
        { "<M-f>", ":find " },
        { "<M-c>", function()
                cmd "w"
                if vim.o.makeprg == "" or vim.o.makeprg == "make" then
                        local makeprg = fn.input "makeprg: "
                        api.nvim_set_option_value ("makeprg", makeprg, { scope = "global" })
                        cmd "silent! make!"
                end
                cmd "silent! make!"
                auq "BufWritePost" { command = "silent! make!" }
        end },
        { "<M-C>", function()
                local makeprg = fn.input "makeprg: "
                api.nvim_set_option_value ("makeprg", makeprg, { scope = "global" })
                if makeprg then cmd "silent! make!" end
                auq "BufWritePost" { command = "silent! make!" }
        end } }

do -- CMD SPLIT
        local function split(mode)
                return function()
                        local command   = L (fn.getcmdline) ()
                        local shell_cmd = command:match "^!%s*(.*)"
                        if shell_cmd then
                                command = L (string.format) ("%s terminal %s", mode, shell_cmd)
                        end
                        if not command:match ("^%s*"..vim.pesc (mode).."%s+") then
                                command = L (string.format) ("%s %s", mode, command)
                        end
                        return "<C-\\>e"..fn.string (command).."<CR><CR>"
                end
        end

        kmq
        { "<M-CR>", split "tab", mode = c, expr = true }
            { "<C-l>", split "vertical", mode = c, expr = true }
            { "<C-j>", split "horizontal", mode = c, expr = true }
end

kmq                   -- CMD EDIT
{ "<C-v>", function() -- PASTE CMDLINE
        fn.setreg ("+", vim.trim (fn.getreg "+"))
        return "<C-r>+"
end, desc = "Cmdline Paste", mode = c, expr = true }
    { "<M-c>", function() -- YANK CMDLINE
            local cmdline = fn.getcmdline
            if cmdline () == "" then return vim.notify ("Nothing to copy.", levels.WARN) end
            fn.setreg ("+", cmdline ())
            vim.notify (cmdline (), nil, { title = "Copied" })
    end, desc = "Yank cmdline", mode = c }
    { "<BS>", function() -- DISABLE BS ON EMPTY CMDLINE
            if fn.getcmdline () ~= "" then return "<BS>" end
    end, desc = "disable <BS> when cmdline is empty", mode = c, expr = true, unique = false }

kmq -- TERMINAL
{ "<M-Esc>", "<C-\\><C-n>", mode = "t" }
    { "<M-n>", term.new, desc = "Terminal new", mode = "t" }
    { "<M-o>", term.pick, desc = "pick terminal", mode = "t" }
    { "<M-T>", term.goTo (-1), desc = "Terminal prev", mode = "t" }
    { "<M-t>", term.goTo (1), desc = "Terminal next", mode = "t" }
    { "<leader>t", term.toggle "vert", desc = "Terminal vertical split", mode = { "n", "t" } }
    { "<leader>T", term.toggle "hor", desc = "Terminal horizontal split", mode = { "n", "t" } }
    { "<leader><leader>t", term.toggle "full", desc = "Terminal fullscreen toggle", mode = { "n", "t" } }

kmq -- INSPECT
{ "<leader>ii", "<cmd>Inspect<CR>", desc = "Inspect at cursor" }
    { "<leader>it", ts.inspect_tree, desc = "TS tree" }
    { "<leader>iq", ts.query.edit, desc = "TS query" }
    { "<leader>in", eval.nodeAtCursor, desc = "Node at cursor" }
    { "<leader>ia", eval.inspectNodeAncestors, desc = "Node ancestors" }
    { "<leader>iL", function() cmd.edit (lsp.log.get_filename ()) end, desc = "LSP log" }
    { "<leader>il", eval.lspCapabilities, desc = "LSP capabilities" }
    { "<leader>ib", eval.bufferInfo, desc = "Buffer info" }
    { "<leader><leader>x", eval.runFile, desc = "Run file" }
    { "<leader>ye", function() -- YANK LAST EX COMMAND
            local command    = vim.trim (fn.getreg ":")
            local last_excmd = command:gsub ("^lua ", ""):gsub ("^= ?", "")
            if last_excmd == "" then return vim.notify ("Nothing to copy", levels.TRACE) end
            local syntax = vim.startswith (command, "lua") and "lua" or "vim"
            vim.notify (last_excmd, nil, { ft = syntax })
            fn.setreg ("+", last_excmd)
    end, desc = "Yank last ex-cmd" }

kmq -- EVAL
{ "<leader>ie", eval.evalNvimLua, desc = "Eval" }
    { "<CR>", eval.evalNvimLua, desc = "Eval", mode = x, ft = "lua" }
    { "<leader>id", function() -- NEXT DIAGNOSTIC
            vim.notify (vim.inspect (diag.get_next ()), nil, { ft = "lua" })
    end, desc = "Next diagnostic" }
    { "<leader>iE", function() -- EVAL LUA EXPRESSION
            local selection = fn.mode () == "n" and "" or fn.getregion (fn.getpos ".", fn.getpos "v")[1]
            return ":lua  = "..selection
    end, desc = "Eval lua expr", mode = nx, expr = true }

kmq -- WINDOW
{ "<M-Space>", "<C-\\><C-n><C-w>w", desc = "Cycle windows", mode = { "n", "t" } }
    { "<M-W>", "<cmd>only<CR>", desc = "Close other windows" }
    { "<M-n>", "<cmd>vertical split #<CR>", desc = "Split altfile" }
    { "<C-n>", "<cmd>messages<CR>", desc = "Open messages window/pager" }
submode "n" "<leader>w" "Win Mode" { -- WINDOW
        { "h",       "<C-w>h",  nowait = true },
        { "j",       "<C-w>j",  nowait = true },
        { "k",       "<C-w>k",  nowait = true },
        { "l",       "<C-w>l",  nowait = true },
        { "<up>",    "<C-w>3-", nowait = true },
        { "<down>",  "<C-w>3+", nowait = true },
        { "<left>",  "<C-w>3<", nowait = true },
        { "<right>", "<C-w>3>", nowait = true } }

kmq -- BUFFER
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
            if pcall (cmd.close) then return end
            local buf_cnt = fn.getbufinfo { buflisted = 1 }
            if #buf_cnt == 1 then
                    return vim.notify ("Only one buffer open", levels.WARN)
            end
            cmd "bdelete"
    end, desc = "Close window/buffer" }
    { "H", function() -- PREVIOUS BUFFER
            if bo.buftype ~= "" then return end
            cmd.bprevious ()
    end, desc = "Prev Buffer" }
    { "L", function() -- NEXT BUFFER
            if bo.buftype ~= "" then return end
            cmd.bnext ()
    end, desc = "Next Buffer" }

do -- MACROS
        local reg  = "r"
        local rec  = "0"
        local edit = "7"
        local play = "9"
        kmq
        { rec, nano.startOrStopRecording (rec, reg), desc = "Start/stop recording" }
            { play, nano.playRecording (reg), desc = "Play recording" }
            { edit, nano.editMacro (reg), desc = "Edit macro" }
end

kmq -- REFACTORING
{ "<leader>fd", ":global //d<Left><Left>", desc = "delete matching lines" }
    { "<LocalLeader>n", lsp.buf.rename, desc = "LSP rename" }
    { "<LocalLeader>m", nano.camelSnakeLspRename, desc = "LSP rename: camel/snake" }

iter { "d", "D" }:each (function(_) -- GOTO DIAGNOSTICS
        kmq { "<M-".._..">", function()
                diag.jump { count = case (_) { [q.lower] = 1, [q.upper] = -1 }, float = false }
        end }
end)

kmq -- MULTICURSOR
{ "Q", "zq", mode = nx }
    { "<C-q>", "Q" }
    { "q<LocalLeader>", "q=" }
    { "<M-,>", function()
            cmd "norm! ]C"
            cmd "norm! k1Q"
            cmd "norm! [C"
            cmd "norm! j"
            cmd "norm! 1q="
    end }
    { "<M-.>", function()
            cmd "norm! 1q="
            cmd "norm! j"
            cmd "norm! 1Q"
            cmd "norm! k"

            --[[
                cmd "norm! [C"
                cmd "norm! j"
                cmd "norm! 1Q"
                cmd "norm! ]C"
                cmd "norm! k"
                cmd "norm! 1q="
            --]]
    end }
    { "<M-m>", function()
            local ns  = api.nvim_create_namespace "nvim.multicursor"
            -- local pat = [[pattern]]
            local pat = fn.expand "<cword>"
            for _, m in ipairs (fn.matchbufline ("%", pat, 1, "$")) do
                    api.nvim_buf_set_extmark (0, ns, m.lnum - 1, m.byteidx, {})
            end
            cmd "norm! 1q="
    end, mode = nx }
    { "QQ", function()
            cmd "normal! 1q="
            auq "CmdAtom" {
                    callback = function(ev)
                            if ev.data.lhs == "QQ" then return end
                            cmd "normal! 2q="
                            return true
                    end,
            }
    end }
    { "<C-c>", function()
            local mc_ns = api.nvim_create_namespace "nvim.multicursor"
            api.nvim_buf_clear_namespace (0, mc_ns, 0, -1)
    end }

kmq -- TOGGLE
{ "<leader>oc", Toggle.concealLvl, desc = "Toggle Conceal" }
