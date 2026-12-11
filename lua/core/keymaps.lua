local X = require "utils.luq".matching.predicate
local T = require "utils.luq".applicator.thunk

local cur  = require "functions.cursed"
local com  = require "functions.comment"
local mag  = require "functions.magnet"
local eval = require "functions.inspect-and-eval"
local nano = require "functions.nano-plugins"
local term = require "functions.terminal"
--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

local b               = vim.b
local bo              = vim.bo
local fn              = vim.fn
local ui              = vim.ui
local api             = vim.api
local cmd             = vim.cmd
local lsp             = vim.lsp
local ts              = vim.treesitter
local diag            = vim.diagnostic
local iter            = vim.iter
local levels          = vim.log.levels

local c  = "c"
local i  = "i"
local o  = "o"
local x  = "x"
local t  = "t"
local nx = { "n", "x" }
local ni = { "n", "i" }
local nt = { "n", "t" }

local p = "<C-\\><C-n>"
--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

kmq -- META
{ "<C-s>", cmd.write, desc = "USER: Save File" }
    { "ZZ", T (term.exit) "quit", desc = "USER: Quit" }
    { "ZR", T (term.exit) "restart!", desc = "USER: Restart" }
    { "ZQ", "<cmd>qall<CR>", desc = "USER: Quit" }
    { "<LocalLeader>k", "<cmd>help!<CR>", desc = "USER: Help", mode = nx }
    { "<leader>S", nano.teleSend "file", desc = "USER: Send file via Telegram" }
    { "<leader>S", nano.teleSend "text", desc = "USER: Send selected text Telegram", mode = x }

kmq -- MOTIONS
{ "_", "0" }
    { "j", "gj", mode = nx }
    { "k", "gk", mode = nx }
    { "J", "2j", mode = o }
    { ",", ",<c-g>u", mode = i }
    { ".", ".<c-g>u", mode = i }
    { ";", ";<c-g>u", mode = i }
    { "<C-a>", function()
            local node = vim.treesitter.get_node ()
            if node ~= nil then
                    local row, col = node:end_ ()
                    pcall (api.nvim_win_set_cursor, 0, { row + 1, col })
            end
    end, desc = "USER: jump to end of current treesitter node", mode = i }

kmq -- SEARCH
{ "\\", "<Esc>/\\%V", desc = "USER: Search in sel", mode = x }
    { "<esc>", "<cmd>nohlsearch<cr><esc>", desc = "USER: Escape and Clear hlsearch", mode = ni, silent = true, unique = false }

kmq -- UNDO
{ "u", "<cmd>silent undo<CR>", desc = "USER: Silent undo" }
    { "U", "<cmd>silent redo<CR>", desc = "USER: Silent redo" }
    { "<LocalLeader>u", ":earlier ", desc = "USER: Undo to earlier" }
    { "<LocalLeader>U", T (cmd.later) (vim.o.undolevels), desc = "USER: Redo all" }
    { "<leader>u", function() -- UNDO TREE
            if not package.loaded["undotree"] then
                    cmd.packadd "nvim.undotree"
            end
            require "undotree".open ()
    end, desc = "USER: Undo Tree" }

kmq -- SUBSTITUTE
{ "S", "v$hP", desc = "USER: Substitute to EOL" }
    { "sg", '<cmd>noau normal! ggVG"_dP<CR>', desc = "USER: Substitute buffer" }
    { "sh", 'vi%"_dP', desc = "USER: Substitute word" }
    { "sH", 'va%"_dP', desc = "USER: Substitute word" }
    { "sw", '<cmd>noau normal! viw"_dPb<CR>', desc = "USER: Substitute word" }
    { "sW", '<cmd>noau normal! viW"_dPb<CR>', desc = "USER: Substitute WORD" }
    { "sb", '<cmd>noau normal! vib"_dP<CR>', desc = "USER: Substitute in parens" }
    { "sB", '<cmd>noau normal! vab"_dP<CR>', desc = "USER: Substitute around parens" }
    { "sr", '<cmd>noau normal! vir"_dP<CR>', desc = "USER: Substitute in brackets" }
    { "sR", '<cmd>noau normal! var"_dP<CR>', desc = "USER: Substitute around brackets" }
    { "sc", '<cmd>noau normal! vic"_dP<CR>', desc = "USER: Substitute in braces" }
    { "sC", '<cmd>noau normal! vac"_dP<CR>', desc = "USER: Substitute around braces" }
    { "sq", '<cmd>noau normal! vi""_dP<CR>', desc = "USER: Substitute in quotes", unique = false }
    { "sQ", '<cmd>noau normal! va""_dP<CR>', desc = "USER: Substitute around quotes", unique = false }
    { "sp", '<cmd>noau normal! vip"_dP<CR>', desc = "USER: Substitute inner paragraph" }
    { "sP", '<cmd>noau normal! vap"_dP<CR>', desc = "USER: Substitute outer paragraph" }

kmq -- EDITING
{ "<", nano.toggleWordCasing, desc = "USER: Toggle lower/Title case" }
    { ">", nano.camelSnakeToggle, desc = "USER: Toggle camelCase and snake_case" }
    { "<C-w>", nano.smartDuplicate, desc = "USER: Duplicate line", nowait = true }
    { "M", "<cmd>. move +1<CR>kJ", desc = "USER: Merge line down" }
    { "+", "[<Space>", desc = "USER: blank above", remap = true }
    { "-", "]<Space>", desc = "USER: blank below", remap = true }
    { "~", "v~", desc = "USER: Toggle char case (w/o moving)" }
    { "m", "J", desc = "USER: Merge line up" }
    { "z.", "1z=", desc = "USER: Fix spelling" }
    { "<C-Space>", '*N"_cgn', desc = "USER: Repeatable edit (cword)", silent = true }
    { "X", function() api.nvim_set_current_line (api.nvim_get_current_line ():sub (1, -2)) end, desc = "USER: Delete char at EoL" }
    { "zl", function() -- SPELL SUGGESTIONS
            local suggestions = fn.spellsuggest (fn.expand "<cword>")
            suggestions       = vim.list_slice (suggestions, 1, 9)
            ui.select (suggestions, { prompt = "Spelling suggestions" }, function(selection)
                    if not selection then return end
                    cmd.normal { '"_ciw'..selection, bang = true }
            end)
    end, desc = "USER: Spell suggestions" }
    { "<C-Space>", function() -- REPEATABLE SELECTION EDIT,
            assert (fn.mode () == "v", "Only visual (character) mode.")
            local selection = fn.getregion (fn.getpos ".", fn.getpos "v")
            fn.setreg ("/", "\\V"..fn.escape (selection[1], [[/\]]))
            return '<Esc>"_cgn'
    end, desc = "USER: Repeatable edit (selection)", mode = x, expr = true }

iter { "(", ")", "[", "]", "{", "}", '"', "'", ",", ".", ";", ":", "\\", "?", "_" } -- APPEND TO EOL
    :each (function(_) ---@param _ string
            kmq { "<leader>"..vim.trim (_), function() api.nvim_set_current_line (api.nvim_get_current_line ().._) end }
    end)

kmq -- TEMPLATE STRING
{ "<M-t>", require "functions.auto-template-str".insertTemplateStr, desc = "USER: Insert template string", mode = i }

kmq -- REGISTERS
{ "x", '"_x', mode = nx }
    { "c", '"_c', mode = nx }
    { "C", '"_C' }
    { "p", "P", mode = x }
    { "p", "]p", desc = "USER: Paste & indent" }
    { "dd", function() -- DONT SAVE EMPTY LINES
            return vim.trim (api.nvim_get_current_line ()) == "" and '"_dd' or "dd"
    end, expr = true }

do
        kmq               -- YANK
        { "y", function() -- STICKY
                b.preYankCursor = api.nvim_win_get_cursor (0)
                return "y"
        end, mode = nx, expr = true }
            { "Y", function() -- STICKY
                    b.preYankCursor = api.nvim_win_get_cursor (0)
                    return "y$"
            end, expr = true, unique = false }
        auq "TextYankPost" {
                desc     = "USER: Sticky yank",
                callback = function()
                        if vim.v.event.operator == "y" and b.preYankCursor then
                                api.nvim_win_set_cursor (0, b.preYankCursor)
                                b.preYankCursor = nil
                        end
                end }
end

do -- YANKRING
        kmq { "<M-p>", '"1p', desc = "USER: Paste from yankring" }
        auq "TextYankPost" {
                desc     = "USER: Yankring",
                callback = function()
                        if vim.v.event.operator ~= "y" then return end
                        for a = 9, 1, -1 do fn.setreg (tostring (a), fn.getreg (tostring (a - 1))) end
                end }
end

kmq -- STICKY PASTE AT EOL
{ "<C-p>", function()
        local cur_line = api.nvim_get_current_line ():gsub ("%s*$", "")
        local reg      = vim.trim (fn.getreg "+")
        api.nvim_set_current_line (cur_line.." "..reg)
end, desc = "USER: Sticky paste at EoL" }

kmq -- PASTE CHARWISE
{ "<C-v>", function()
        local reg = vim.trim (fn.getreg "+":gsub ("\n%s*$", "\n"))
        fn.setreg ("+", reg, "v")
        return "<C-g>u<C-r><C-o>+"
end, desc = "USER: Paste charwise", mode = i, expr = true }

--[[ TEXTOBJECTS
        iter {
                { "c", "{", "curly" },
                { "r", "[", "rectangular" },
                { "m", "W", "WORD" },
                { "q", '"', "double" },
                { "z", "'", "single" },
                { "e", "`", "backtick" },
        }:each (function(_)
                local remap, orig, label = unpack (_)
                kmq
                { "i"..remap, "i"..orig, desc = "USER: inside "..label, mode = { "x", "o" } }
                { "a"..remap, "a"..orig, desc = "USER: outside "..label, mode = { "x", "o" } }
        end)
--]]

kmq -- COMMENT OPERATOR
{ "q", "gc", desc = "USER: Comment operator", mode = nx, remap = true }
    { "qq", "gcc", desc = "USER: Comment line", remap = true }
do -- MULTILINE COMMENT
        kmq
        { "u", "gc", desc = "USER: Multiline comment", mode = o, remap = true }
            { "guu", "guu" }
end
do -- COMMENTS
        kmq
        { "qe", com.commentHr, desc = "USER: Divider" }
            { "q$", T (com.addComment) "eol", desc = "USER: Append Comment" }
            { "qo", T (com.addComment) "below", desc = "USER: Comment Below" }
            { "qO", T (com.addComment) "above", desc = "USER: Comment Above" }
            { "qw", T (com.commentHr) "replaceMode", desc = "USER: Divider + Label" }
            { "qy", com.duplicateLineAsComment, desc = "USER: Duplicate Line as Comment" }
        com.setupReplaceModeHelpersForComments ()
end

kmq -- INDENT `i`
{ "i", function()
        return (vim.trim (api.nvim_get_current_line ()) == "") and '"_cc' or "i"
end, desc = "USER: indented i on empty line", expr = true }

kmq -- VISUAL MODE
{ "<M-v>", "v$o", desc = "USER: Select to EOL" }
    { "<C-v>", "ggVG", desc = "USER: Select all" }
    { "<M-v>", "<cmd>normal! ojo<CR>", desc = "USER: Select line above", mode = x }
    { "<M-V>", "<cmd>normal! oko<CR>", desc = "USER: Select line below", mode = x }
    { "v", "<C-v>", desc = "USER: `vv` starts visual block", mode = x }
    { "V", function()
            cmd ("normal! "..case (fn.mode ()) { V = "ojo", _ = "V" })
    end, desc = "USER: Repeated `V` selects more lines", mode = x }

kmq -- CMDLINE
{ "<M-left>", "<C-b>", desc = "USER: Goto start of cmdline", mode = c }
    { "<M-right>", "<C-e>", desc = "USER: Goto end of cmdline", mode = c }
    { "<left>", "<Space><BS><Left>", desc = "USER: Cmdline move left", mode = c, unique = true }
    { "<right>", "<Space><BS><Right>", desc = "USER: Cmdline move right", mode = c, unique = true }
    { "<up>", "<C-p>", desc = "USER: Cmdline completion scroll up", mode = c }
    { "<down>", "<C-n>", desc = "USER: Cmdline completion scroll down", mode = c }

submap (nx) "<M-x>" "ex-commands" { -- EX-COMMANDS
        { "<C-x>", ":GaussSolve<CR>",                                   desc = "Solve equation",                    oneshot = true, mode = nx },
        { "<M-x>", "<cmd>@:<CR>",                                       desc = "USER: Repeat last command",         oneshot = true },
        { "<M-y>", "<cmd>%y<CR><Esc>",                                  desc = "USER: Yank entire buffer",          oneshot = true, silent = true },
        { "<M-f>", ":find ",                                            desc = "USER: Find file" },
        { "<M-w>", ":s///g<left><left><left>",                          desc = "USER: Find & replace",              mode = x },
        { "<M-g>", T (nano.far "g") (),                                 desc = "USER: Global command",              mode = x },
        { "<M-g>", T (nano.far "g") (T (fn.input) "glob-pattern: "),    desc = "USER: Global command" },
        { "<M-G>", T (nano.far "g") (T (fn.expand) "<cword>"),          desc = "USER: Global command" },
        { "<M-w>", T (nano.far "%s") (T (fn.input) "search-pattern: "), desc = "USER: Find & replace" },
        { "<M-W>", T (nano.far "%s") (T (fn.expand) "<cword>"),         desc = "USER: Replace <cword> under cursor" },
        { "<M-d>", function() -- DELETE MATCHING LINES
                local input = fn.input "delete-line: "
                return input ~= "" and cmd (":g/"..input.."/d")
        end, desc = "USER: Delete matching lines" },
        { "<M-r>", function() -- RELOAD CONFIG FILE
                local input   = fn.input "source-lua: "
                local luafile = vim.endswith (input, ".lua") and input or input..".lua"
                local command = "luafile "..fn.stdpath "config".."/"
                return input ~= "" and cmd (command..luafile)
        end, desc = "USER: Source config file" },
        { "<M-c>", function() -- COMPILE
                cmd "w"
                if vim.o.makeprg == "" or vim.o.makeprg == "make" then
                        ui.input ({
                                          prompt = "compile-command:",
                                          win    = {
                                                  ft     = "bash",
                                                  border = Border.Default.None,
                                                  width  = vim.o.columns,
                                                  col    = vim.o.columns,
                                                  row    = vim.o.lines,
                                          },
                                  }, function(_)
                                          if not _ or _ == "" then return end
                                          api.nvim_set_option_value ("makeprg", _, { scope = "global" })
                                          cmd "silent! make!"
                                  end)
                end
                cmd "silent! make!"
                -- auq "BufWritePost" { group = api.nvim_create_augroup ("USER: compile", { clear = true }), command = "silent! make!" }
        end, desc = "USER: Use last compilation command", oneshot = true },
        { "<M-C>", function() -- COMPILE
                ui.input ({
                                  prompt = "compile-command:",
                                  win    = {
                                          ft     = "bash",
                                          border = Border.Default.None,
                                          width  = vim.o.columns,
                                          col    = vim.o.columns,
                                          row    = vim.o.lines,
                                  },
                          }, function(_)
                                  if not _ or _ == "" then return end
                                  api.nvim_set_option_value ("makeprg", _, { scope = "global" })
                                  cmd "silent! make!"
                          end)
                -- auq "BufWritePost" { group = api.nvim_create_augroup ("USER: compile", { clear = true }), command = "silent! make!" }
        end, desc = "USER: Enter compilation command", oneshot = true } }

do -- CMD SPLIT
        local split = function(mode)
                return function()
                        local command   = fn.getcmdline
                        local shell_cmd = command:match "^!%s*(.*)"
                        return "<C-\\>e"
                            ..fn.string (guard {
                                    { shell_cmd,                                          ("%s terminal %s"):format (mode, shell_cmd) },
                                    { not command:match ("^%s*"..vim.pesc (mode).."%s+"), ("%s terminal %s"):format (mode, shell_cmd) } })
                            .."<CR><CR>"
                end
        end
        kmq
        { "<M-CR>", split "tab", mode = c, expr = true }
            { "<C-l>", split "vertical", mode = c, expr = true }
            { "<C-j>", split "horizontal", mode = c, expr = true }
end

kmq -- CMD EDIT
{ "<C-v>", function()
        fn.setreg ("+", vim.trim (fn.getreg "+"))
        return "<C-r>+"
end, desc = "USER: Cmdline Paste", mode = c, expr = true }
    { "<M-c>", function()
            local cmdline = fn.getcmdline
            if cmdline () == "" then return vim.notify ("Nothing to copy.", levels.WARN) end
            fn.setreg ("+", cmdline ())
            vim.notify (cmdline (), nil, { title = "Copied" })
    end, desc = "USER: Yank cmdline", mode = c }
    { "<BS>", function()
            return fn.getcmdline () ~= "" and "<BS>"
    end, desc = "USER: disable <BS> when cmdline is empty", mode = c, expr = true, unique = false }

kmq -- TERMINAL
{ "<M-Esc>", "<C-\\><C-n>", mode = t }
    { "<M-n>", term.new, desc = "USER: Terminal new", mode = t }
    { "<M-o>", term.pick, desc = "USER: pick terminal", mode = t }
    { "<M-T>", T (term.goTo) (-1), desc = "USER: Terminal prev", mode = t }
    { "<M-t>", T (term.goTo) (1), desc = "USER: Terminal next", mode = t }
    { "<leader>t", T (term.toggle) "vert", desc = "USER: Terminal vertical split", mode = nt }
    { "<leader>T", T (term.toggle) "hor", desc = "USER: Terminal horizontal split", mode = nt }
    { "<leader><leader>t", T (term.toggle) "full", desc = "USER: Terminal fullscreen toggle", mode = nt }

kmq -- INSPECT
{ "<leader>ii", "<cmd>Inspect<CR>", desc = "USER: Inspect at cursor" }
    { "<leader>it", ts.inspect_tree, desc = "USER: TS tree" }
    { "<leader>iq", ts.query.edit, desc = "USER: TS query" }
    { "<leader>ib", eval.bufferInfo, desc = "USER: Buffer info" }
    { "<leader>in", eval.nodeAtCursor, desc = "USER: Node at cursor" }
    { "<leader>ia", eval.inspectNodeAncestors, desc = "USER: Node ancestors" }
    { "<leader>il", eval.lspCapabilities, desc = "USER: LSP capabilities" }
    { "<leader>iL", T (cmd.edit) (lsp.log.get_filename ()), desc = "USER: LSP log" }
    { "<leader><leader>x", eval.runFile, desc = "USER: Run file" }
    { "<leader>ye", function() -- YANK LAST EX COMMAND
            local command    = vim.trim (fn.getreg ":")
            local last_excmd = command:gsub ("^lua ", ""):gsub ("^= ?", "")
            if last_excmd == "" then return vim.notify ("Nothing to copy", levels.TRACE) end
            local syntax = vim.startswith (command, "lua") and "lua" or "vim"
            vim.notify (last_excmd, nil, { ft = syntax })
            fn.setreg ("+", last_excmd)
    end, desc = "USER: Yank last ex-cmd" }

kmq -- EVAL
{ "<leader>ie", eval.evalNvimLua, desc = "USER: Eval" }
    { "<CR>", eval.evalNvimLua, desc = "USER: Eval", mode = x, ft = "lua" }
    { "<leader>id", T (vim.notify) (vim.inspect (diag.get_next ()), nil, { ft = "lua" }), desc = "USER: Next diagnostic" }
    { "<leader>iE", function() -- EVAL LUA EXPRESSION
            local selection = fn.mode () == "n" and "" or fn.getregion (fn.getpos ".", fn.getpos "v")[1]
            return ":lua  = "..selection
    end, desc = "USER: Eval lua expr", mode = nx, expr = true }

kmq -- WINDOW
{ "<M-Space>", p.."<C-w>w", desc = "USER: Cycle windows", mode = nt }
    { "<M-W>", "<cmd>only<CR>", desc = "USER: Close other windows" }
    { "<M-n>", "<cmd>vertical split #<CR>", desc = "USER: Split altfile" }
    { "<C-n>", "<cmd>messages<CR>", desc = "USER: Open messages window/pager" }
submap (nt) "<C-e>" "window" { -- WINDOW
        { "<C-h>",     p.."<C-w>h",  mode = nt },
        { "<C-j>",     p.."<C-w>j",  mode = nt },
        { "<C-k>",     p.."<C-w>k",  mode = nt },
        { "<C-l>",     p.."<C-w>l",  mode = nt },
        { "<C-up>",    p.."<C-w>3-", mode = nt },
        { "<C-down>",  p.."<C-w>3+", mode = nt },
        { "<C-left>",  p.."<C-w>3<", mode = nt },
        { "<C-right>", p.."<C-w>3>", mode = nt } }

kmq -- BUFFER
{ "&", "<C-^>", desc = "USER: Toggle buffer", unique = false }
    { "<M-r>", cmd.edit, desc = "USER: Reload buffer" }
    { "<M-b>", mag.gotoAltFile, desc = "USER: Alt file" }
    { "<M-B>", mag.gotoMostChangedFile, desc = "USER: Most changed file" }
    { "<M-w>", function() -- DELETE WINDOW/BUFFER
            cmd "silent! update"
            if bo.buftype == "terminal" then return cmd "bwipeout!" end
            if pcall (cmd.close) then return end
            local buf_cnt = fn.getbufinfo { buflisted = 1 }
            if #buf_cnt == 1 then return vim.notify ("Only one buffer open", levels.WARN) end
            cmd "bdelete"
    end, desc = "USER: Close window/buffer", mode = nt }
    { "H", function() -- PREVIOUS BUFFER
            if bo.buftype ~= "" then return end
            cmd.bprevious ()
    end, desc = "USER: Prev Buffer" }
    { "L", function() -- NEXT BUFFER
            if bo.buftype ~= "" then return end
            cmd.bnext ()
    end, desc = "USER: Next Buffer" }

do -- MACROS
        local reg  = "r"
        local rec  = "0"
        local edit = "7"
        local play = "9"
        kmq
        { rec, T (nano.startOrStopRecording) (rec, reg), desc = "USER: Start/stop recording" }
            { play, T (nano.playRecording) (reg), desc = "USER: Play recording" }
            { edit, T (nano.editMacro) (reg), desc = "USER: Edit macro" }
end

iter { "d", "D" }:each (function(_) -- GOTO DIAGNOSTICS
        kmq { "<M-".._..">", T (diag.jump) { count = case (_) { [X.lower] = 1, [X.upper] = -1 }, float = false } }
end)

kmq -- MULTICURSOR
{ "<C-q>", "zq", mode = nx }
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
    end }
    { "<M-m>", function()
            local ns = api.nvim_create_namespace "nvim.multicursor"
            api.nvim_buf_clear_namespace (0, ns, 0, -1)
            -- local pat = [[pattern]]
            local pat = fn.expand "<cword>"
            iter (fn.matchbufline ("%", pat, 1, "$"))
                :each (function(_) api.nvim_buf_set_extmark (0, ns, _.lnum - 1, _.byteidx, {}) end) ---@diagnostic disable-line: undefined-field
            cmd "norm! 1q="
    end, mode = nx }
    { "QQ", function()
            cmd "normal! 1q="
            auq "CmdAtom" {
                    callback = function(ev)
                            if ev.data.lhs == "QQ" then return end
                            cmd "normal! 2q="
                            return true
                    end }
    end }
    { "<C-c>", T (api.nvim_buf_clear_namespace) (0, api.nvim_create_namespace "nvim.multicursor", 0, -1) }

submap (nx) "<M-q>" "multicursor" {
        { "<M-a>", cur.align,                                           oneshot = true },
        { "<M-c>", T (api.nvim_buf_clear_namespace) (0, cur.ns, 0, -1), oneshot = true },
}

kmq -- TOGGLE
{ "<leader>oc", Toggle.concealLvl, desc = "USER: Toggle Conceal" }
