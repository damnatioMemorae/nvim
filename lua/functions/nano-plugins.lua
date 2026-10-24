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

local q = require "utils.luq".Matching.Patterns
local T = require "utils.luq".Applicators.thunk

---- MACRO ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

---@param toggleKey string
---@param reg string
local function startOrStopRecording(toggleKey, reg)
        return function()
                assert (#toggleKey == 1, "toggleKey must be a single character")
                local not_recording = fn.reg_recording () == ""
                if not_recording then
                        cmd.normal { "q"..reg, bang = true }
                        return
                end
                local prev_macro = fn.getreg (reg)
                cmd.normal { "q", bang = true }
                local macro = fn.getreg (reg):sub (1, -(#toggleKey + 1))
                if macro ~= "" then
                        fn.setreg (reg, macro)
                        local msg = fn.keytrans (macro)
                        vim.notify (msg, levels.TRACE, { title = "Recorded", icon = "󰃽" })
                else
                        fn.setreg (reg, prev_macro)
                        vim.notify ("Aborted.", levels.TRACE, { title = "Recording", icon = "󰃾" })
                end
        end
end

---@param reg string vim register (single letter)
local function playRecording(reg)
        return function()
                local has_recording = fn.getreg (reg) ~= ""
                if has_recording then
                        cmd.normal { "@"..reg, bang = true }
                else
                        local msg = "There is no recording."
                        vim.notify (msg, levels.WARN, { title = "Recording", icon = "󰃾" })
                end
        end
end

local function editMacro(reg)
        return function()
                local macro_content = fn.getreg (reg)
                local title         = ("macro [%s]"):format (reg)
                local fun           = function(input)
                        if not input then return end
                        fn.setreg (reg, input)
                        vim.notify (input, nil)
                end
                ui.input ({ prompt = title, default = macro_content }, fun)
        end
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
                [q.upper] = "guiw",
                [q.lower] = "guiwgewgUl",
                _         = "gUiw",
        }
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
                cword:find (snake_pattern), rename (camel_cased),
                cword:find (camel_pattern), rename (snake_cased),
                T (vim.notify) (msg, level, { title = title }),
        }
end

---- SMART DUPLICATE -----------------------------------------------------------------------------------------------------------------------------------------------------------------------

local function smartDuplicate()
        local row, col   = unpack (api.nvim_win_get_cursor (0))
        local line       = api.nvim_get_current_line ()
        local target_col = ("---@param"):find "%-%-%-@%w+ " or line:find "[:=] " or col
        local gsub       = T (function(...) return line:gsub (...) end)
        local com        = case (bo.filetype) {
                javascript = gsub ("^(%s*)if(.+{)$", "%1} else if%2"),
                python     = gsub ("^(%s*)if( .*:)$", "%1elif%2"),
                lua        = gsub ("^(%s*)if( .* then)$", "%1elseif%2"),
                zsh        = gsub ("^(%s*)if( .* then)$", "%1elif%2"),
                css        = gsub ("(%a+):", {
                        top    = "bottom:",
                        bottom = "top:",
                        right  = "left:",
                        left   = "right:",
                        light  = "dark:",
                        dark   = "light:",
                        width  = "height:",
                        height = "width:",
                }),
                markdown   = gsub ("^(%s*)(%d+)%. ", function(indent, num)
                        return indent..tonumber (num) + 1 .. ". "
                end),
                _          = gsub ("^(%s*)(%d+)%. ", function(indent, num)
                        return indent..tonumber (num) + 1 .. ". "
                end),
        }
        api.nvim_buf_set_lines (0, row, row, false, { com })
        api.nvim_win_set_cursor (0, { row + 1, target_col })
end

---- f & F ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

---@param char "f"|"F"
local function fF(char)
        local target  = fn.getcharstr ()
        local pattern = [[\V\C]]..target
        fn.setreg ("/",    pattern)
        fn.search (pattern, char == "f" and "" or "b")
        v.searchforward = 1
end

---- FORMATTING ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------

local function formatWithFallback()
        guard {
                #lsp.get_clients { method = "textDocument/formatting", bufnr = 0 } > 0,
                function()
                        case (bo.ft) { markdown = function() cmd "silent update! %q":format (api.nvim_buf_get_name (0)) end }
                        lsp.buf.format ()
                end, function()
                cmd [[% substitute_\s\+$__e]]
                cmd [[% substitute _\(\n\n\)\n\+_\1_e]]
                cmd [[silent! /^\%(\n*.\)\@!/,$ delete]]
        end }
end

---- SCROLL OTHER WINDOWS ------------------------------------------------------------------------------------------------------------------------------------------------------------------

---@param lines integer
local function scrollLspOrOtherWin(lines)
        return function()
                local winid = b.lsp_floating_preview
                if not winid then
                        local other_win = iter (api.nvim_tabpage_list_wins (0))
                            :find (function(win)
                                    local not_floating = api.nvim_win_get_config (win).relative == ""
                                    local not_this_win = api.nvim_get_current_win () ~= win
                                    return not_floating and not_this_win
                            end)
                        winid = other_win
                end
                if not winid then
                        vim.notify ("No other window found", levels.WARN)
                        return
                end
                api.nvim_win_call (winid, function() fn.winrestview { topline = fn.winsaveview ().topline + lines } end)
        end
end

---- TELEGRAM SEND -------------------------------------------------------------------------------------------------------------------------------------------------------------------------

local function send(mode, content)
        local args = case (mode) {
                file = { "telegram-send", "--file" },
                text = { "telegram-send", "--format", "markdown" },
        }
        table.insert (args, content or "") ---@diagnostic disable-line: param-type-mismatch
        vim.system (args, {}, function(out) ---@diagnostic disable-line: param-type-mismatch
                local ok = out.code == 0
                vim.schedule (function()
                        vim.notify (
                                (ok and "Sent %s %s" or "Couldn't send %s %s"):format (mode, content),
                                (ok and levels.INFO or levels.ERROR)
                        )
                end)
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
        local content = case (mode) {
                text = makeText,
                file = T (fn.expand) "%:p",
        }
        return function(_) return send (mode, _ or content) end
end

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
return {
        camelSnakeLspRename  = camelSnakeLspRename,
        camelSnakeToggle     = camelSnakeToggle,
        editMacro            = editMacro,
        fF                   = fF,
        formatWithFallback   = formatWithFallback,
        playRecording        = playRecording,
        scrollLspOrOtherWin  = scrollLspOrOtherWin,
        smartDuplicate       = smartDuplicate,
        startOrStopRecording = startOrStopRecording,
        teleSend             = teleSend,
        toggleWordCasing     = toggleWordCasing,
}
