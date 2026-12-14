local nano = require "functions.nano-plugins"
local term = require "functions.terminal"
kmq -- META
{ "<C-s>", vim.cmd.write, desc = "USER: Save File" }
    { "ZZ", T (term.exit) "quit", desc = "USER: Quit" }
    { "ZR", T (term.exit) "restart!", desc = "USER: Restart" }
    { "ZQ", "<cmd>qall<CR>", desc = "USER: Quit" }
    { "<LocalLeader>k", "<cmd>help!<CR>", desc = "USER: Help", mode = { "n", "x" } }
    { "<leader>S", nano.teleSend "file", desc = "USER: Send file via Telegram" }
    { "<leader>S", nano.teleSend "text", desc = "USER: Send selected text Telegram", mode = "x" }

kmq -- TERMINAL
{ "<M-Esc>", "<C-\\><C-n>", mode = "t" }
    { "<M-n>", term.new, desc = "USER: Terminal new", mode = "t" }
    { "<M-o>", term.pick, desc = "USER: pick terminal", mode = "t" }
    { "<M-T>", T (term.goTo) (-1), desc = "USER: Terminal prev", mode = "t" }
    { "<M-t>", T (term.goTo) (1), desc = "USER: Terminal next", mode = "t" }
    { "<leader>t", T (term.toggle) "vert", desc = "USER: Terminal vertical split", mode = { "n", "t" } }
    { "<leader>T", T (term.toggle) "hor", desc = "USER: Terminal horizontal split", mode = { "n", "t" } }
    { "<leader><leader>t", T (term.toggle) "full", desc = "USER: Terminal fullscreen toggle", mode = { "n", "t" } }

kmq -- MOTIONS
{ "_", "0" }
    { "j", "gj", mode = { "n", "x" } }
    { "k", "gk", mode = { "n", "x" } }
    { "J", "2j", mode = "o" }
    { ",", ",<c-g>u", mode = "i" }
    { ".", ".<c-g>u", mode = "i" }
    { ";", ";<c-g>u", mode = "i" }
    { "<C-a>", function()
            local node = vim.treesitter.get_node ()
            if node ~= nil then
                    local row, col = node:end_ ()
                    pcall (vim.api.nvim_win_set_cursor, 0, { row + 1, col })
            end
    end, desc = "USER: jump to end of current treesitter node", mode = "i" }

kmq -- SEARCH
{ "\\", "<Esc>/\\%V", desc = "USER: Search in sel", mode = "x" }
    { "<esc>", "<cmd>nohlsearch<cr><esc>", desc = "USER: Escape and Clear hlsearch", mode = { "n", "i" }, silent = true, unique = false }

kmq -- UNDO
{ "u", "<cmd>silent undo<CR>", desc = "USER: Silent undo" }
    { "U", "<cmd>silent redo<CR>", desc = "USER: Silent redo" }
    { "<LocalLeader>u", ":earlier ", desc = "USER: Undo to earlier" }
    { "<LocalLeader>U", T (vim.cmd.later) (vim.o.undolevels), desc = "USER: Redo all" }
    { "<leader>u", function() -- UNDO TREE
            if not package.loaded["undotree"] then
                    vim.cmd.packadd "nvim.undotree"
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
    { "X", function() vim.api.nvim_set_current_line (vim.api.nvim_get_current_line ():sub (1, -2)) end, desc = "USER: Delete char at EoL" }
    { "zl", function() -- SPELL SUGGESTIONS
            local suggestions = vim.fn.spellsuggest (vim.fn.expand "<cword>")
            suggestions       = vim.list_slice (suggestions, 1, 9)
            vim.ui.select (suggestions, { prompt = "Spelling suggestions" }, function(selection)
                    if not selection then return end
                    vim.cmd.normal { '"_ciw'..selection, bang = true }
            end)
    end, desc = "USER: Spell suggestions" }
    { "<C-Space>", function() -- REPEATABLE SELECTION EDIT,
            assert (vim.fn.mode () == "v", "Only visual (character) mode.")
            local selection = vim.fn.getregion (vim.fn.getpos ".", vim.fn.getpos "v")
            vim.fn.setreg ("/", "\\V"..vim.fn.escape (selection[1], [[/\]]))
            return '<Esc>"_cgn'
    end, desc = "USER: Repeatable edit (selection)", mode = "x", expr = true }

foreach { "(", ")", "[", "]", "{", "}", '"', "'", ",", ".", ";", ":", "\\", "?", "_" } (function(_) -- APPEND TO EOL
        kmq { "<leader>"..vim.trim (_), function() vim.api.nvim_set_current_line (vim.api.nvim_get_current_line ().._) end }
end)

kmq -- TEMPLATE STRING
{ "<M-t>", require "functions.auto-template-str".insertTemplateStr, desc = "USER: Insert template string", mode = "i" }

kmq -- REGISTERS
{ "x", '"_x', mode = { "n", "x" } }
    { "c", '"_c', mode = { "n", "x" } }
    { "C", '"_C' }
    { "p", "P", mode = "x" }
    { "p", "]p", desc = "USER: Paste & indent" }
    { "dd", function() -- DONT SAVE EMPTY LINES
            return vim.trim (vim.api.nvim_get_current_line ()) == "" and '"_dd' or "dd"
    end, expr = true }

do
        kmq               -- YANK
        { "y", function() -- STICKY
                vim.b.preYankCursor = vim.api.nvim_win_get_cursor (0)
                return "y"
        end, mode = { "n", "x" }, expr = true }
            { "Y", function() -- STICKY
                    vim.b.preYankCursor = vim.api.nvim_win_get_cursor (0)
                    return "y$"
            end, expr = true, unique = false }
        auq "TextYankPost" {
                desc     = "USER: Sticky yank",
                callback = function()
                        if vim.v.event.operator == "y" and vim.b.preYankCursor then
                                vim.api.nvim_win_set_cursor (0, vim.b.preYankCursor)
                                vim.b.preYankCursor = nil
                        end
                end }
end

do -- YANKRING
        kmq { "<M-p>", '"1p', desc = "USER: Paste from yankring" }
        auq "TextYankPost" {
                desc     = "USER: Yankring",
                callback = function()
                        if vim.v.event.operator ~= "y" then return end
                        for a = 9, 1, -1 do vim.fn.setreg (tostring (a), vim.fn.getreg (tostring (a - 1))) end
                end }
end

kmq -- STICKY PASTE AT EOL
{ "<C-p>", function()
        local cur_line = vim.api.nvim_get_current_line ():gsub ("%s*$", "")
        local reg      = vim.trim (vim.fn.getreg "+")
        vim.api.nvim_set_current_line (cur_line.." "..reg)
end, desc = "USER: Sticky paste at EoL" }

kmq -- PASTE CHARWISE
{ "<C-v>", function()
        local reg = vim.trim (vim.fn.getreg "+":gsub ("\n%s*$", "\n"))
        vim.fn.setreg ("+", reg, "v")
        return "<C-g>u<C-r><C-o>+"
end, desc = "USER: Paste charwise", mode = "i", expr = true }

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

local com = require "functions.comment"
kmq -- COMMENT OPERATOR
{ "q", "gc", desc = "USER: Comment operator", mode = { "n", "x" }, remap = true }
    { "qq", "gcc", desc = "USER: Comment line", remap = true }
do -- MULTILINE COMMENT
        kmq
        { "u", "gc", desc = "USER: Multiline comment", mode = "o", remap = true }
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
        return (vim.trim (vim.api.nvim_get_current_line ()) == "") and '"_cc' or "i"
end, desc = "USER: indented i on empty line", expr = true }

kmq -- VISUAL MODE
{ "<M-v>", "v$o", desc = "USER: Select to EOL" }
    { "<C-v>", "ggVG", desc = "USER: Select all" }
    { "<M-v>", "normal! ojo", desc = "USER: Select further", mode = "x" }
    { "v", "<C-v>", desc = "USER: `vv` starts visual block", mode = "x" }
    { "V", function()
            vim.cmd ("normal! "..case (vim.fn.mode ()) { V = "ojo", _ = "V" })
    end, desc = "USER: Repeated `V` selects more lines", mode = "x" }
foreach { "{", "}", "B", "E" } (function(_) -- VISUAL MOTIONS
        kmq { "<M-"..vim.trim (_)..">", _, mode = "x" }
end)
foreach { "{", "}", "B", "E" } (function(_) -- VISUAL MOTIONS
        kmq { vim.trim (_), function() vim.cmd ("normal! o".._.."o") end, mode = "x" }
end)

kmq -- CMDLINE
{ "<M-left>", "<C-b>", desc = "USER: Goto start of cmdline", mode = "c" }
    { "<M-right>", "<C-e>", desc = "USER: Goto end of cmdline", mode = "c" }
    { "<left>", "<Space><BS><Left>", desc = "USER: Cmdline move left", mode = "c", unique = true }
    { "<right>", "<Space><BS><Right>", desc = "USER: Cmdline move right", mode = "c", unique = true }
    { "<up>", "<C-p>", desc = "USER: Cmdline completion scroll up", mode = "c" }
    { "<down>", "<C-n>", desc = "USER: Cmdline completion scroll down", mode = "c" }

submap { "n", "x" } "<M-x>" "USER: ex-commands" { -- EX-COMMANDS
        { "<C-x>", ":GaussSolve<CR>",                                       desc = "Solve equation",                    oneshot = true, mode = { "n", "x" } },
        { "<M-x>", "<cmd>@:<CR>",                                           desc = "USER: Repeat last command",         oneshot = true },
        { "<M-y>", "<cmd>%y<CR><Esc>",                                      desc = "USER: Yank entire buffer",          oneshot = true, silent = true },
        { "<M-f>", ":find ",                                                desc = "USER: Find file" },
        { "<M-w>", ":s///g<left><left><left>",                              desc = "USER: Find & replace",              mode = "x" },
        { "<M-g>", T (nano.far "g") (),                                     desc = "USER: Global command",              mode = "x" },
        { "<M-g>", T (nano.far "g") (T (vim.fn.input) "glob-pattern: "),    desc = "USER: Global command" },
        { "<M-G>", T (nano.far "g") (T (vim.fn.expand) "<cword>"),          desc = "USER: Global command" },
        { "<M-w>", T (nano.far "%s") (T (vim.fn.input) "search-pattern: "), desc = "USER: Find & replace" },
        { "<M-W>", T (nano.far "%s") (T (vim.fn.expand) "<cword>"),         desc = "USER: Replace <cword> under cursor" },
        { "<M-d>", function() -- DELETE MATCHING LINES
                local input = vim.fn.input "delete-line: "
                return input ~= "" and vim.cmd (":g/"..input.."/d")
        end, desc = "USER: Delete matching lines" },
        { "<M-r>", function() -- RELOAD CONFIG FILE
                local input   = vim.fn.input "source-lua: "
                local luafile = vim.endswith (input, ".lua") and input or input..".lua"
                local command = "luafile "..vim.fn.stdpath "config".."/"
                return input ~= "" and vim.cmd (command..luafile)
        end, desc = "USER: Source config file" },
        { "<M-c>", function() -- COMPILE
                vim.cmd "w"
                if vim.o.makeprg == "" or vim.o.makeprg == "make" then
                        local cfg = {
                                ft     = "bash",
                                border = Border.Default.None,
                                width  = vim.o.columns,
                                col    = vim.o.columns,
                                row    = vim.o.lines,
                        }
                        vim.ui.input ({ prompt = "compile-command:", win = cfg }, function(_)
                                if not _ or _ == "" then return end
                                vim.api.nvim_set_option_value ("makeprg", _, { scope = "global" })
                                vim.cmd "silent! make!"
                        end)
                end
                vim.cmd "silent! make!"
                -- auq "BufWritePost" { group = api.nvim_create_augroup ("USER: compile", { clear = true }), command = "silent! make!" }
        end, desc = "USER: Use last compilation command", oneshot = true },
        { "<M-C>", function() -- COMPILE
                local cfg = {
                        ft     = "bash",
                        border = Border.Default.None,
                        width  = vim.o.columns,
                        col    = vim.o.columns,
                        row    = vim.o.lines,
                }
                vim.ui.input ({ prompt = "compile-command:", win = cfg }, function(_)
                        if not _ or _ == "" then return end
                        vim.api.nvim_set_option_value ("makeprg", _, { scope = "global" })
                        vim.cmd "silent! make!"
                end)
                -- auq "BufWritePost" { group = api.nvim_create_augroup ("USER: compile", { clear = true }), command = "silent! make!" }
        end, desc = "USER: Enter compilation command", oneshot = true } }

do -- CMD SPLIT
        local split = function(mode)
                return function()
                        local cmd       = vim.fn.getcmdline ()
                        local shell_cmd = cmd:match "^!%s*(.*)"
                        return "<C-\\>e"
                            ..vim.fn.string (guard {
                                    { shell_cmd,                                      ("%s terminal %s"):format (mode, shell_cmd) },
                                    { not cmd:match ("^%s*"..vim.pesc (mode).."%s+"), ("%s terminal %s"):format (mode, shell_cmd) } })
                            .."<CR><CR>"
                end
        end
        kmq
        { "<M-CR>", split "tab", mode = "c", expr = true }
            { "<C-l>", split "vertical", mode = "c", expr = true }
            { "<C-j>", split "horizontal", mode = "c", expr = true }
end

kmq -- CMD EDIT
{ "<C-v>", function()
        vim.fn.setreg ("+", vim.trim (vim.fn.getreg "+"))
        return "<C-r>+"
end, desc = "USER: Cmdline Paste", mode = "c", expr = true }
    { "<M-c>", function()
            local cmdline = vim.fn.getcmdline
            if cmdline () == "" then return vim.notify ("Nothing to copy.", vim.log.levels.WARN) end
            vim.fn.setreg ("+", cmdline ())
            vim.notify (cmdline (), nil, { title = "Copied" })
    end, desc = "USER: Yank cmdline", mode = "c" }
    { "<BS>", function()
            return vim.fn.getcmdline () ~= "" and "<BS>"
    end, desc = "USER: disable <BS> when cmdline is empty", mode = "c", expr = true, unique = false }

local eval = require "functions.inspect-and-eval"
kmq -- INSPECT
{ "<leader>ii", "<cmd>Inspect<CR>", desc = "USER: Inspect at cursor" }
    { "<leader>it", vim.treesitter.inspect_tree, desc = "USER: TS tree" }
    { "<leader>iq", vim.treesitter.query.edit, desc = "USER: TS query" }
    { "<leader>ib", eval.bufferInfo, desc = "USER: Buffer info" }
    { "<leader>in", eval.nodeAtCursor, desc = "USER: Node at cursor" }
    { "<leader>ia", eval.inspectNodeAncestors, desc = "USER: Node ancestors" }
    { "<leader>il", eval.lspCapabilities, desc = "USER: LSP capabilities" }
    { "<leader>iL", T (vim.cmd.edit) (vim.lsp.log.get_filename ()), desc = "USER: LSP log" }
    { "<leader><leader>x", eval.runFile, desc = "USER: Run file" }
    { "<leader>ye", function() -- YANK LAST EX COMMAND
            local command    = vim.trim (vim.fn.getreg ":")
            local last_excmd = command:gsub ("^lua ", ""):gsub ("^= ?", "")
            if last_excmd == "" then return vim.notify ("Nothing to copy", vim.log.levels.TRACE) end
            local syntax = vim.startswith (command, "lua") and "lua" or "vim"
            vim.notify (last_excmd, nil, { ft = syntax })
            vim.fn.setreg ("+", last_excmd)
    end, desc = "USER: Yank last ex-cmd" }

kmq -- EVAL
{ "<leader>ie", eval.evalNvimLua, desc = "USER: Eval" }
    { "<CR>", eval.evalNvimLua, desc = "USER: Eval", mode = "x", ft = "lua" }
    { "<leader>id", T (vim.notify) (vim.inspect (vim.diagnostic.get_next ()), nil, { ft = "lua" }), desc = "USER: Next diagnostic" }
    { "<leader>iE", function() -- EVAL LUA EXPRESSION
            local selection = vim.fn.mode () == "n" and "" or vim.fn.getregion (vim.fn.getpos ".", vim.fn.getpos "v")[1]
            return ":lua  = "..selection
    end, desc = "USER: Eval lua expr", mode = { "n", "x" }, expr = true }

kmq -- WINDOW
{ "<M-Space>", "<C-\\><C-n><C-w>w", desc = "USER: Cycle windows", mode = { "n", "t" } }
    { "<M-W>", "<cmd>only<CR>", desc = "USER: Close other windows" }
    { "<M-n>", "<cmd>vertical split #<CR>", desc = "USER: Split altfile" }
    { "<C-n>", "<cmd>messages<CR>", desc = "USER: Open messages window/pager" }
submap { "n", "t" } "<C-e>" "USER: window" { -- WINDOW
        { "<C-h>",     "<C-\\><C-n><C-w>h",  mode = { "n", "t" } },
        { "<C-j>",     "<C-\\><C-n><C-w>j",  mode = { "n", "t" } },
        { "<C-k>",     "<C-\\><C-n><C-w>k",  mode = { "n", "t" } },
        { "<C-l>",     "<C-\\><C-n><C-w>l",  mode = { "n", "t" } },
        { "<C-up>",    "<C-\\><C-n><C-w>3-", mode = { "n", "t" } },
        { "<C-down>",  "<C-\\><C-n><C-w>3+", mode = { "n", "t" } },
        { "<C-left>",  "<C-\\><C-n><C-w>3<", mode = { "n", "t" } },
        { "<C-right>", "<C-\\><C-n><C-w>3>", mode = { "n", "t" } } }

local mag = require "functions.magnet"
kmq -- BUFFER
{ "&", "<C-^>", desc = "USER: Toggle buffer", unique = false }
    { "<M-r>", vim.cmd.edit, desc = "USER: Reload buffer" }
    { "<M-b>", mag.gotoAltFile, desc = "USER: Alt file" }
    { "<M-B>", mag.gotoMostChangedFile, desc = "USER: Most changed file" }
    { "<M-w>", function() -- DELETE WINDOW/BUFFER
            vim.cmd "silent! update"
            if vim.bo.buftype == "terminal" then return vim.cmd "bwipeout!" end
            if pcall (vim.cmd.close) then return end
            local buf_cnt = vim.fn.getbufinfo { buflisted = 1 }
            if #buf_cnt == 1 then return vim.notify ("Only one buffer open", vim.log.levels.WARN) end
            vim.cmd "bdelete"
    end, desc = "USER: Close window/buffer", mode = { "n", "t" } }
    { "H", function() -- PREVIOUS BUFFER
            if vim.bo.buftype ~= "" then return end
            vim.cmd.bprevious ()
    end, desc = "USER: Prev Buffer" }
    { "L", function() -- NEXT BUFFER
            if vim.bo.buftype ~= "" then return end
            vim.cmd.bnext ()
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

foreach { "d", "D" } (function(_) -- GOTO DIAGNOSTICS
        kmq { "<M-".._..">", T (vim.diagnostic.jump) { count = case (_) { [X.lower] = 1, [X.upper] = -1 }, float = false } }
end)

local cur = require "functions.cursed"
kmq -- MULTICURSOR
{ "q<LocalLeader>", "q=" }
    { "<M-.>", cur.nextWord }
    { "<M-.>", cur.nextSel, mode = "x" }
    { "<M-m>", cur.everyWord }
    { "<M-m>", cur.everySel, mode = "x" }
submap { "n", "x" } "<M-c>" "USER: multicursor" {
        { "<M-a>", cur.align, oneshot = true },
        { "<M-c>", cur.clear, oneshot = true } }

kmq -- TOGGLE
{ "<leader>oc", Toggle.concealLvl, desc = "USER: Toggle Conceal" }
