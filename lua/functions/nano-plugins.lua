local misc = require "utils.misc"
local M    = {}
---- MACRO ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
---@param toggleKey string
---@param reg string
function M.startOrStopRecording(toggleKey, reg)
        vim.api.nvim_exec_autocmds "CursorHold" -- NOTE: for `incline.nvim`
        assert (#toggleKey == 1, "toggleKey must be a single character")
        local not_recording = vim.fn.reg_recording () == ""
        if not_recording then return vim.cmd.normal { "q"..reg, bang = true } end
        local prev_macro = vim.fn.getreg (reg)
        vim.cmd.normal { "q", bang = true }
        local macro = vim.fn.getreg (reg):sub (1, -(#toggleKey + 1))
        if macro ~= "" then
                vim.fn.setreg (reg, macro)
                local msg = vim.fn.keytrans (macro)
                vim.notify (msg, vim.log.levels.TRACE, { title = "Recorded" })
        else
                vim.fn.setreg (reg, prev_macro)
                vim.notify ("Aborted", vim.log.levels.TRACE, { title = "Recording" })
        end
end

---@param reg string vim register (single letter)
function M.playRecording(reg)
        local has_recording = vim.fn.getreg (reg) ~= ""
        if has_recording then
                vim.cmd.normal { "@"..reg, bang = true }
        else
                local msg = "There is no recording."
                vim.notify (msg, vim.log.levels.WARN, { title = "Recording" })
        end
end

function M.editMacro(reg)
        local macro_content = vim.fn.getreg (reg)
        local title         = ("macro [%s]"):format (reg)
        local cfg           = {
                { prompt = "",    default = macro_content, win = { ft = "vim", title = title } },
                { prompt = title, default = macro_content, win = { ft = "vim", border = Border.Default.None, width = vim.o.columns, col = vim.o.columns, row = vim.o.lines } } }
        vim.ui.input (head (cfg), function(input)
                if not input then return end
                vim.fn.setreg (reg, input)
                vim.notify (input, nil)
        end)
end

---- TOGGLE CASE ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
function M.camelSnakeToggle()
        local cword     = vim.fn.expand "<cword>"
        local snake_pat = "_(%w)"
        local camel_pat = "([%l%d])(%u)"
        local new_word  = cword:find (snake_pat)
            and cword:gsub (snake_pat, function(_) return _:upper () end)
            or cword:gsub (camel_pat, function(c1, c2) return c1.."_"..c2:lower () end)
        if not new_word then
                vim.notify ("Neither a snake_case nor camelCase", vim.log.levels.WARN)
                return
        end
        local line = vim.api.nvim_get_current_line ()
        local cur  = vim.api.nvim_win_get_cursor (0)
        local start, ending
        while true do
                start, ending = line:find (cword, ending or 1, true)
                if start <= cur[2] + 1 and ending >= cur[2] + 1 then break end
        end
        local new_line = line:sub (1, start - 1)..new_word..line:sub (ending + 1)
        vim.api.nvim_set_current_line (new_line)
end

-- UPPER -> lower -> Title -> UPPER -> …
function M.toggleWordCasing()
        local prev_cursor = vim.api.nvim_win_get_cursor (0)
        local command     = case (vim.fn.expand "<cword>") {
                [X.upper] = "guiw",
                [X.lower] = "guiwgewgUl",
                _         = "gUiw" }
        vim.cmd.normal { command, bang = true }
        vim.api.nvim_win_set_cursor (0, prev_cursor)
end

---- LSP CASE RENAME -----------------------------------------------------------------------------------------------------------------------------------------------------------------------
function M.camelSnakeLspRename()
        local cword         = vim.fn.expand "<cword>"
        local snake_pattern = "_(%w)"
        local camel_pattern = "([%l%d])(%u)"
        local snake_cased   = cword:gsub ("([%l%d])(%u)", "%1_%2"):lower ()
        local camel_cased   = cword:gsub ("_(%w)", function(c1) return c1:upper () end)
        local level         = vim.log.levels.WARN
        local msg           = "Neither snake_case nor camelCase: "..cword
        local title         = "LSP Rename"
        local rename        = T (vim.lsp.buf.rename)
        guard {
                { cword:find (snake_pattern), rename (camel_cased) },
                { cword:find (camel_pattern), rename (snake_cased) },
                T (vim.notify) (msg, level, { title = title }) }
end

---- SMART DUPLICATE -----------------------------------------------------------------------------------------------------------------------------------------------------------------------
function M.smartDuplicate()
        local row, col   = unpack (vim.api.nvim_win_get_cursor (0))
        local line       = vim.api.nvim_get_current_line ()
        local target_col = ("---@param"):find "%-%-%-@%w+ " or line:find "[:=] " or col
        local com        = case (vim.bo.filetype) {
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
        misc.Lines.insert { false, vim.api.nvim_get_current_buf () } (row) (com)
        vim.api.nvim_win_set_cursor (0, { row + 1, target_col })
end

---- FIND & REPLACE ------------------------------------------------------------------------------------------------------------------------------------------------------------------------
function M.far(command)
        return function(fst)
                local pat = vim.fn.mode () == "v"
                    and vim.trim (table.concat (require "utils.misc".visLines (), ""))
                    or fst ()
                if pat ~= "" then
                        local prompt = case (command) {
                                ["%s"] = "replace ["..pat.."] with",
                                g      = "["..pat.."] command" }
                        local snd    = vim.fn.input (prompt..": ")
                        if snd then
                                return pat ~= ""
                                    and snd ~= ""
                                    and (command == "%s" and snd ~= pat or command == "g")
                                    and vim.cmd (command.."/"..pat.."/"..(command == "%s" and snd.."/g" or snd))
                        end
                end
        end
end

---- COMPILER ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
function M.make()
        vim.cmd "w"
        return case (vim.go.makeprg) {
                [{ "", "make" }] = function()
                        local cfg = {
                                ft     = "bash",
                                row    = vim.o.lines,
                                col    = vim.o.columns,
                                width  = vim.o.columns,
                                border = Border.Default.None,
                        }
                        return vim.ui.input ({ prompt = "compile-command:", prompt_pos = "left", win = cfg }, function(_)
                                if not _ or _ == "" then return end
                                vim.api.nvim_set_option_value ("makeprg", _, { scope = "global" })
                                vim.cmd "silent! make!"
                        end)
                end,
                _                = function() vim.cmd "silent! make!" end }
end

---- f & F ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
---@param char "f"|"F"
function M.fF(char)
        local target  = vim.fn.getcharstr ()
        local pattern = [[\V\C]]..target
        vim.fn.setreg ("/",     pattern)
        vim.fn.search (pattern, char == "f" and "" or "b")
        vim.v.searchforward = 1
end

---- FORMATTING ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------
function M.formatWithFallback()
        local function formatMd()
                case (vim.bo.ft) { markdown = function() vim.cmd "silent update! %q":format (vim.api.nvim_buf_get_name (0)) end }
                vim.lsp.buf.format ()
        end
        return guard {
                { #vim.lsp.get_clients { method = "textDocument/formatting", bufnr = 0 } > 0, formatMd },
                function()
                        vim.cmd [[% substitute_\s\+$__e]]
                        vim.cmd [[% substitute _\(\n\n\)\n\+_\1_e]]
                        vim.cmd [[silent! /^\%(\n*.\)\@!/,$ delete]]
                end }
end

---- SCROLL OTHER WINDOWS ------------------------------------------------------------------------------------------------------------------------------------------------------------------
---@param lines integer
function M.scrollLspOrOtherWin(lines)
        local winid = vim.b.lsp_floating_preview
        if not winid then
                local other_win = vim.iter (vim.api.nvim_tabpage_list_wins (0))
                    :find (function(_) ---@param _ integer
                            local not_floating = vim.api.nvim_win_get_config (_).relative == ""
                            local not_this_win = vim.api.nvim_get_current_win () ~= _
                            return not_floating and not_this_win
                    end)
                winid           = other_win
        end
        if not winid then return vim.notify ("No other window found.", vim.log.levels.WARN) end
        vim.api.nvim_win_call (winid, T (vim.fn.winrestview) { topline = vim.fn.winsaveview ().topline + lines })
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
                        (ok and vim.log.levels.INFO or vim.log.levels.ERROR))
        end)
end

local function makeText()
        local lang   = vim.bo.filetype
        local start  = vim.fn.getpos "v"
        local finish = vim.fn.getpos "."
        if start[2] > finish[2] or (start[2] == finish[2] and start[3] > finish[3]) then
                start, finish = finish, start
        end
        local lines = vim.api.nvim_buf_get_text (0, start[2] - 1, start[3] - 1, finish[2] - 1, finish[3], {})
        local text  = table.concat (lines, "\n")
        return ("```%s\n%s\n```"):format (lang, text)
end

---@param mode "file"|"text"
function M.teleSend(mode)
        return function(content)
                content = content or case (mode) {
                        text = makeText,
                        file = T (vim.fn.expand) "%:p" }
                send (mode, content)
        end
end

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
return M
