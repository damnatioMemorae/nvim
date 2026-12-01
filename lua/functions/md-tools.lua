local b      = vim.b
local bo     = vim.bo
local fn     = vim.fn
local ui     = vim.ui
local ts     = vim.ts
local api    = vim.api
local cmd    = vim.cmd
local lsp    = vim.lsp
local opt    = vim.opt
local net    = vim.net
local levels = vim.log.levels

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

---@param startWrap string|"mdlink"
---@param endWrap? string
local function wrap(startWrap, endWrap)
        if not endWrap then endWrap = startWrap end
        local mode = fn.mode ()
        if mode == "V" then
                return vim.notify ("Visual line mode not supported", levels.WARN)
        end
        local row, col     = unpack (api.nvim_win_get_cursor (0))
        local use_big_word = startWrap == "`"
        local text         = ""
        if mode == "n" then
                local cursor_char = api.nvim_get_current_line ():sub (col + 1, col + 1)
                if not cursor_char:find "%w" and not use_big_word then
                        return vim.notify ("String under cursor is not a word or number.", levels.WARN)
                end
                text = startWrap == "`" and fn.expand "<cWORD>" or fn.expand "<cword>"
        elseif mode == "v" then
                cmd.normal { '"zy', bang = true }
                text = fn.getreg "z"
        end
        local insert = startWrap..text..endWrap
        local clipboard_url
        if startWrap == "mdlink" then
                local clipb   = fn.getreg "+"
                clipboard_url = clipb:match "^#[%w-]+$"
                    or clipb:match [[^%l%l%l+://[^%s)%]}"'`>]+]]
                    or ""
                insert        = ("[%s](%s)"):format (text, clipboard_url)
        end
        local prev_opt    = opt.iskeyword:get () ---@cast prev_opt vim.Option
        local should_undo = false
        if mode == "n" then
                opt.iskeyword:append { startWrap:sub (1, 1), endWrap:sub (1, 1) }
                local cword = use_big_word and fn.expand "<cWORD>" or fn.expand "<cword>"
                should_undo = (not use_big_word and cword == insert)
                    or (use_big_word and vim.startswith (insert, startWrap:rep (2)))
                if should_undo then insert = use_big_word and text:sub (2, -2) or text end
        end
        case (mode) {
                n = function()
                        local word_arg = startWrap == "`" and "W" or "w"
                        cmd.normal { '"_ci'..word_arg..insert, bang = true }
                        opt.iskeyword = prev_opt
                end,
                v = function()
                        cmd.normal { "gv", bang = true }
                        cmd.normal { '"_c'..insert, bang = true }
                end,
                i = function()
                        local cur_line = api.nvim_get_current_line ()
                        local new_line = cur_line:sub (1, col)..insert..cur_line:sub (col + 1)
                        api.nvim_set_current_line (new_line)
                end }
        if startWrap == "mdlink" then
                api.nvim_win_set_cursor (0, { row, col + 1 })
                if clipboard_url == "" and text ~= "" then cmd.normal { "f)", bang = true } end
        else
                local offset = should_undo and - #startWrap or #startWrap
                api.nvim_win_set_cursor (0, { row, col + offset })
        end
        if text == "" or clipboard_url == "" then cmd.startinsert () end
end

---@param key "o"|"O"|"<CR>"
local function autoBullet(key)
        assert (
                key == "o" or key == "O" or key == "<CR>",
                "`autoBullet()` only accepts `o`, `O`, or `<CR>`"
        )
        local row, col          = unpack (api.nvim_win_get_cursor (0))
        local indent, continued = "", ""
        local ln                = row
        repeat
                local line = api.nvim_buf_get_lines (0, ln - 1, ln, false)[1]
                ln         = ln - 1
                if ln == 0 then break end
                indent           = line:match "^%s*"
                local task       = line:match "^%s*([-*+] %[[x ]%] )"
                local list       = not task and line:match "^%s*([-*+] )"
                local blockquote = line:match "^%s*(>+ )"
                local num        = line:match "^%s*(%d+%. )"
                continued        = list or task or num or blockquote or ""
                if num then continued = num:gsub ("%d+", function(n) return tostring (tonumber (n) + 1) end) end
        until continued ~= "" or indent == ""
        if continued ~= "" then continued = indent..continued end
        local line       = api.nvim_get_current_line ()
        local empty_list = ((continued ~= "") and vim.trim (indent..continued) == vim.trim (line))
            or line:match "^%s*%d+%. $"
        case (key) {
                [{ "o", "O" }] = function(_)
                        if _ == "O" then row = row - 1 end
                        api.nvim_buf_set_lines (0, row, row, false, { continued })
                        api.nvim_win_set_cursor (0, { row + 1, 1 })
                        cmd.startinsert { bang = true }
                end,
                ["<CR>"]       = function()
                        if empty_list then api.nvim_set_current_line "" end
                        local before_cur, after_cur = line:sub (1, col), line:sub (col + 1)
                        if vim.startswith (after_cur, continued) then continued = "" end
                        local next_line = continued..after_cur
                        api.nvim_buf_set_lines (0, row - 1, row, false, { before_cur, next_line })
                        api.nvim_win_set_cursor (0, { row + 1, #continued })
                end }
end

local function followMdlinkOrWikilink()
        local mdlink_pattern   = "%[.-]%((.-)%)"
        local wikilink_pattern = "%[%[.-]]"
        local url_pattern      = [[%l+://[^%s)%]}"'`>]+]]
        local row, col         = unpack (api.nvim_win_get_cursor (0))
        local mdlink, wikilink, url
        local ln               = row
        local line             = api.nvim_get_current_line ()
        local idx              = 0
        col                    = col + 1
        while true do
                local partial_line  = line:sub (idx)
                local _, mdlink_end = partial_line:find (mdlink_pattern)
                local _, wiki_end   = partial_line:find (wikilink_pattern)
                local _, url_end    = partial_line:find (url_pattern)
                local link_end      = math.min (
                        mdlink_end or math.huge,
                        wiki_end or math.huge,
                        url_end or math.huge
                )
                if link_end == math.huge then break end
                if col <= idx + link_end then
                        if link_end == mdlink_end then
                                mdlink = partial_line:match (mdlink_pattern)
                        elseif link_end == wiki_end then
                                wikilink = partial_line:match (wikilink_pattern)
                        else
                                url = partial_line:match (url_pattern)
                        end
                end
                idx = idx + link_end
        end
        local max_forward = 10
        local total_lines = api.nvim_buf_line_count (0)
        while not (mdlink or wikilink or url) do
                ln = ln + 1
                if ln > total_lines or ln > row + max_forward then
                        local msg = ("Could not find URL, mdlink, or wikilink within %d lines."):format (max_forward)
                        return vim.notify (msg, levels.WARN)
                end
                line               = api.nvim_buf_get_lines (0, ln - 1, ln, false)[1]
                local mdlink_start = line:find (mdlink_pattern)
                local wiki_start   = line:find (wikilink_pattern)
                local url_start    = line:find (url_pattern)
                local closest      = math.min (mdlink_start
                                               or math.huge, wiki_start
                                               or math.huge, url_start
                                               or math.huge)
                case (closest) {
                        [mdlink_start] = function() mdlink = line:match (mdlink_pattern) end,
                        [wiki_start]   = function() wikilink = line:match (wikilink_pattern) end,
                        [url_start]    = function() url = line:match (url_pattern) end }
        end
        if mdlink or url then
                local is_file_link = not url and not vim.startswith (mdlink, "http")
                if is_file_link then return cmd.edit (vim.uri_decode (mdlink)) end
                local target_col = mdlink and line:find (mdlink_pattern) or line:find (url_pattern)
                api.nvim_win_set_cursor (0, { ln, target_col - 1 })
                ui.open (mdlink or url)
        elseif wikilink then
                local target_col = line:find (wikilink, nil, true)
                api.nvim_win_set_cursor (0, { ln, target_col - 1 })
                local has_definition_provider =
                    lsp.get_clients { bufnr = 0, method = "textDocument/definition" }[1]
                assert (has_definition_provider, "No LSP client supporting `textDocument/definition` found.")
                lsp.buf.definition ()
        end
end

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

---@param type "list"|"task"
local function cycle(type)
        local lnum, col = unpack (api.nvim_win_get_cursor (0))
        local cur_line  = api.nvim_get_current_line ()
        local updated
        case (type) {
                list = function()
                        updated = cur_line:gsub ("^(%s*)([%d.*+-]+ )", function(indent, list)
                                local is_task = cur_line:find "^%s*[*+-] %[[ x-]%] "
                                if is_task then return indent..list end
                                if list:find "[*+-] " then return indent.."1. " end
                                if list:find "%d+%. " then return indent end
                                return indent..list
                        end)
                        if updated == cur_line then
                                updated = cur_line
                                    :gsub ("^(%s*)[*+-] %[[ x-]%] ", "%1")
                                    :gsub ("^#+ ", "")
                                    :gsub ("^(%s*)(.*)", "%1- %2")
                        end
                end,
                task = function()
                        updated = cur_line:gsub ("^%s*[*+-] %[[ x-]%] ", function(task)
                                return task:gsub ("%[[ x-]%]", {
                                        ["[ ]"] = "[x]",
                                        ["[x]"] = "[-]",
                                        ["[-]"] = "[ ]",
                                })
                        end)
                        if updated == cur_line then
                                updated = cur_line
                                    :gsub ("^(%s*)%d+%. ", "%1")
                                    :gsub ("^(%s*)[*+-] ", "%1")
                                    :gsub ("^(%s*)(.*)", "%1- [ ] %2")
                        end
                end,
                _    = function() error (("Unknown type for `.cycle()`: `%s`"):format (type)) end }
        api.nvim_set_current_line (updated)
        local diff = #updated - #cur_line
        api.nvim_win_set_cursor (0, { lnum, math.max (1, col + diff) })
end

local function codeBlockFromClipboard()
        assert (bo.ft == "markdown", "Only for Markdown files.")
        local code     = fn.getreg "+":gsub ("%s*$", ""):gsub ("^%s*\n", "")
        local dedented = vim.text.indent (0, code)
        local lines    = vim.split (dedented, "\n")
        local row      = api.nvim_win_get_cursor (0)[1]
        table.insert (lines, 1,     "```")
        table.insert (lines, "```")
        api.nvim_buf_set_lines (0, row - 1, row, false, lines)
        api.nvim_win_set_cursor (0, { row, 1 })
        cmd.startinsert { bang = true }
end

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

---@param url string
---@return string placeholder
---@async
local function getTitleForUrl(url)
        b.fetch_count     = (b.fetch_count or 0) + 1
        local placeholder = " fetching title #"..b.fetch_count
        local bufnr       = api.nvim_get_current_buf ()
        net.request (url, {}, vim.schedule_wrap (function(err, out)
                if err then return vim.notify (err, levels.ERROR) end
                local title = vim.trim (out.body:match "<title.->(.-)</title>" or "")
                title       = title
                    :gsub ("[\n\r]+", " ")
                    :gsub ("  +", " ")
                    :gsub ("^GitHub %- ", "")
                    :gsub (" · GitHub$", "")
                    :gsub ("&amp;", "&")
                    :gsub ("&#x27;", "'")
                    :gsub ("&#039;t", "'")
                    :gsub ("%[", "\\[")
                    :gsub ("%]", "\\]")
                if title == "" then vim.notify "No title found." end
                local lines = api.nvim_buf_get_lines (bufnr, 0, -1, false)
                local row, col
                for lnum, line in ipairs (lines) do
                        col = line:find (placeholder, nil, true)
                        row = lnum
                        if col then break end
                end
                assert (col, "Placeholder not found, it has likely been changed.")
                local updated_line = lines[row]:gsub (vim.pesc (placeholder), vim.pesc (title))
                api.nvim_buf_set_lines (bufnr, row - 1, row, false, { updated_line })
                if title == "" and api.nvim_get_current_buf () == bufnr then
                        api.nvim_win_set_cursor (0, { row, col - 1 })
                        cmd.startinsert ()
                end
        end))
        return placeholder
end

local function addTitleToUrl()
        assert (bo.ft == "markdown", "Only for Markdown files.")
        local line = api.nvim_get_current_line ()
        local url  = line:match [[<?%l+://%S+>?]]
        if vim.endswith (url, ")") then return vim.notify "Already Markdown link." end
        local inner_url   = url:gsub (">$", ""):gsub ("^<", "")
        local placeholder = getTitleForUrl (inner_url)
        if not placeholder then return end
        local url_start, url_end = line:find (url, nil, true)
        local updated_line       = line:sub (1, url_start - 1)
            ..("[%s](%s)"):format (placeholder, inner_url)
            ..line:sub (url_end + 1)
        api.nvim_set_current_line (updated_line)
end

---updates any
---@param reg '"'|"+"|string
---@return nil
local function addTitleToUrlIfMarkdown(reg)
        if bo.ft ~= "markdown" or bo.buftype ~= "" then return end
        local node = ts.get_node ()
        if node and node:type () == "code_fence_content" then return end
        if node and node:type () == "html_block" then return end
        local col               = api.nvim_win_get_cursor (0)[2]
        local char_under_cursor = api.nvim_get_current_line ():sub (col + 1, col + 1)
        if char_under_cursor:find "[()<>]" then return end
        local clipb = fn.getreg (reg)
        local url   = clipb:match "^%l+://%S+$"
        if not url then return end
        local placeholder = getTitleForUrl (url)
        local mdlink      = ("[%s](%s)"):format (placeholder, url)
        fn.setreg (reg, mdlink)
end

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
return {
        wrap                    = wrap,
        autoBullet              = autoBullet,
        followMdlinkOrWikilink  = followMdlinkOrWikilink,
        cycle                   = cycle,
        codeBlockFromClipboard  = codeBlockFromClipboard,
        addTitleToUrl           = addTitleToUrl,
        addTitleToUrlIfMarkdown = addTitleToUrlIfMarkdown,
}
