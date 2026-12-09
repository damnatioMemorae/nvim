local X    = require "utils.luq".matching.predicate
local T    = require "utils.luq".applicator.thunk
local misc = require "utils.misc"

local o      = vim.o
local b      = vim.b
local v      = vim.v
local bo     = vim.bo
local fn     = vim.fn
local ui     = vim.ui
local cmd    = vim.cmd
local api    = vim.api
local lsp    = vim.lsp
local iter   = vim.iter
local levels = vim.log.levels

---- MACRO ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
---@param toggleKey string
---@param reg string
local function startOrStopRecording(toggleKey, reg)
        api.nvim_exec_autocmds "CursorHold" -- NOTE: for `incline.nvim`
        assert (#toggleKey == 1, "toggleKey must be a single character")
        local not_recording = fn.reg_recording () == ""
        if not_recording then return cmd.normal { "q"..reg, bang = true } end
        local prev_macro = fn.getreg (reg)
        cmd.normal { "q", bang = true }
        local macro = fn.getreg (reg):sub (1, -(#toggleKey + 1))
        if macro ~= "" then
                fn.setreg (reg, macro)
                local msg = fn.keytrans (macro)
                vim.notify (msg, levels.TRACE, { title = "Recorded" })
        else
                fn.setreg (reg, prev_macro)
                vim.notify ("Aborted", levels.TRACE, { title = "Recording" })
        end
end

---@param reg string vim register (single letter)
local function playRecording(reg)
        local has_recording = fn.getreg (reg) ~= ""
        if has_recording then
                cmd.normal { "@"..reg, bang = true }
        else
                local msg = "There is no recording."
                vim.notify (msg, levels.WARN, { title = "Recording" })
        end
end

local function editMacro(reg)
        local macro_content = fn.getreg (reg)
        local title         = ("macro [%s]"):format (reg)
        local cfg           = {
                { prompt = "",     default = macro_content, win = { ft = "vim", title = title } },
                { prompt = title,  default = macro_content, win = { ft = "vim", border = Border.Default.None, width = o.columns, col = o.columns, row = o.lines } } }
        ui.input (cfg[1], function(input)
                if not input then return end
                fn.setreg (reg, input)
                vim.notify (input, nil)
        end)
end

---- TOGGLE CASE ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
local function camelSnakeToggle()
        local cword     = fn.expand "<cword>"
        local snake_pat = "_(%w)"
        local camel_pat = "([%l%d])(%u)"
        local new_word  = cword:find (snake_pat)
            and cword:gsub (snake_pat, function(_) return _:upper () end)
            or cword:gsub (camel_pat, function(c1, c2) return c1.."_"..c2:lower () end)
        if not new_word then
                vim.notify ("Neither a snake_case nor camelCase", levels.WARN)
                return
        end
        local line = api.nvim_get_current_line ()
        local cur  = api.nvim_win_get_cursor (0)
        local start, ending
        while true do
                start, ending = line:find (cword, ending or 1, true)
                if start <= cur[2] + 1 and ending >= cur[2] + 1 then break end
        end
        local new_line = line:sub (1, start - 1)..new_word..line:sub (ending + 1)
        api.nvim_set_current_line (new_line)
end

-- UPPER -> lower -> Title -> UPPER -> …
local function toggleWordCasing()
        local prev_cursor = api.nvim_win_get_cursor (0)
        local command     = case (fn.expand "<cword>") {
                [X.upper] = "guiw",
                [X.lower] = "guiwgewgUl",
                _         = "gUiw" }
        cmd.normal { command, bang = true }
        api.nvim_win_set_cursor (0, prev_cursor)
end

---- LSP CASE RENAME -----------------------------------------------------------------------------------------------------------------------------------------------------------------------
local function camelSnakeLspRename()
        local cword         = fn.expand "<cword>"
        local snake_pattern = "_(%w)"
        local camel_pattern = "([%l%d])(%u)"
        local snake_cased   = cword:gsub ("([%l%d])(%u)", "%1_%2"):lower ()
        local camel_cased   = cword:gsub ("_(%w)", function(c1) return c1:upper () end)
        local level         = levels.WARN
        local msg           = "Neither snake_case nor camelCase: "..cword
        local title         = "LSP Rename"
        local rename        = T (lsp.buf.rename)
        guard {
                { cword:find (snake_pattern), rename (camel_cased) },
                { cword:find (camel_pattern), rename (snake_cased) },
                T (vim.notify) (msg, level, { title = title }) }
end

---- SMART DUPLICATE -----------------------------------------------------------------------------------------------------------------------------------------------------------------------
local function smartDuplicate()
        local row, col   = unpack (api.nvim_win_get_cursor (0))
        local line       = api.nvim_get_current_line ()
        local target_col = ("---@param"):find "%-%-%-@%w+ " or line:find "[:=] " or col
        local com        = case (bo.filetype) {
                javascript = line:gsub ("^(%s*)if(.+{)$", "%1} else if%2"),
                python     = line:gsub ("^(%s*)if( .*:)$", "%1elif%2"),
                lua        = line:gsub ("^(%s*)if( .* then)$", "%1elseif%2"),
                zsh        = line:gsub ("^(%s*)if( .* then)$", "%1elif%2"),
                css        = line:gsub ("(%a+):", {
                        top    = "bottom:",
                        bottom = "top:",
                        right  = "left:",
                        left   = "right:",
                        light  = "dark:",
                        dark   = "light:",
                        width  = "height:",
                        height = "width:",
                }),
                markdown   = line:gsub ("^(%s*)(%d+)%. ", function(indent, num)
                        return indent..tonumber (num) + 1 .. ". "
                end),
                _          = line:gsub ("^(%s*)(%d+)%. ", function(indent, num)
                        return indent..tonumber (num) + 1 .. ". "
                end) }
        api.nvim_buf_set_lines (0, row, row, false, { com })
        api.nvim_win_set_cursor (0, { row + 1, target_col })
end

---- FIND & REPLACE ------------------------------------------------------------------------------------------------------------------------------------------------------------------------
local function far(command)
        return function(fst)
                local pat = fn.mode () == "v" and vim.trim (table.concat (misc.visLines (), "")) or fst ()
                if pat ~= "" then
                        local prompt = case (command) {
                                ["%s"] = "replace ["..pat.."] with",
                                g      = "["..pat.."] command" }
                        local snd    = fn.input (prompt..": ")
                        if snd then
                                return pat ~= ""
                                    and snd ~= ""
                                    and (command == "%s" and snd ~= pat or command == "g")
                                    and cmd (command.."/"..pat.."/"..(command == "%s" and snd.."/g" or snd))
                        end
                end
        end
end

---- f & F ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
---@param char "f"|"F"
local function fF(char)
        local target  = fn.getcharstr ()
        local pattern = [[\V\C]]..target
        fn.setreg ("/",     pattern)
        fn.search (pattern, char == "f" and "" or "b")
        v.searchforward = 1
end

---- FORMATTING ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------
local function formatWithFallback()
        local function formatMd()
                case (bo.ft) { markdown = function() cmd "silent update! %q":format (api.nvim_buf_get_name (0)) end }
                lsp.buf.format ()
        end
        return guard {
                { #lsp.get_clients { method = "textDocument/formatting", bufnr = 0 } > 0, formatMd },
                function()
                        cmd [[% substitute_\s\+$__e]]
                        cmd [[% substitute _\(\n\n\)\n\+_\1_e]]
                        cmd [[silent! /^\%(\n*.\)\@!/,$ delete]]
                end }
end

---- SCROLL OTHER WINDOWS ------------------------------------------------------------------------------------------------------------------------------------------------------------------
---@param lines integer
local function scrollLspOrOtherWin(lines)
        local winid = b.lsp_floating_preview
        if not winid then
                local other_win = iter (api.nvim_tabpage_list_wins (0))
                    :find (function(_) ---@param _ integer
                            local not_floating = api.nvim_win_get_config (_).relative == ""
                            local not_this_win = api.nvim_get_current_win () ~= _
                            return not_floating and not_this_win
                    end)
                winid           = other_win
        end
        if not winid then return vim.notify ("No other window found.", levels.WARN) end
        api.nvim_win_call (winid, T (fn.winrestview) { topline = fn.winsaveview ().topline + lines })
end

---- TELEGRAM SEND -------------------------------------------------------------------------------------------------------------------------------------------------------------------------
local function send(mode, content)
        local args = case (mode) {
                file = { "telegram-send", "--file" },
                text = { "telegram-send", "--format", "markdown" } }
        table.insert (args, content or "") ---@diagnostic disable-line: param-type-mismatch
        vim.system (args, {}, function(out) ---@diagnostic disable-line: param-type-mismatch
                local ok = out.code == 0
                vim.notify (
                        (ok and "Sent %s %s" or "Couldn't send %s %s"):format (mode, content),
                        (ok and levels.INFO or levels.ERROR))
        end)
end

local function makeText()
        local lang   = bo.filetype
        local start  = fn.getpos "v"
        local finish = fn.getpos "."
        if start[2] > finish[2] or (start[2] == finish[2] and start[3] > finish[3]) then
                start, finish = finish, start
        end
        local lines = api.nvim_buf_get_text (0, start[2] - 1, start[3] - 1, finish[2] - 1, finish[3], {})
        local text  = table.concat (lines, "\n")
        return ("```%s\n%s\n```"):format (lang, text)
end

---@param mode "file"|"text"
local function teleSend(mode)
        return function(content)
                content = content or case (mode) {
                        text = makeText,
                        file = T (fn.expand) "%:p" }
                send (mode, content)
        end
end

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
return {
        camelSnakeLspRename  = camelSnakeLspRename,
        camelSnakeToggle     = camelSnakeToggle,
        editMacro            = editMacro,
        fF                   = fF,
        far                  = far,
        formatWithFallback   = formatWithFallback,
        playRecording        = playRecording,
        scrollLspOrOtherWin  = scrollLspOrOtherWin,
        smartDuplicate       = smartDuplicate,
        startOrStopRecording = startOrStopRecording,
        teleSend             = teleSend,
        toggleWordCasing     = toggleWordCasing,
}
