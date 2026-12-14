local icons = require "plugins.real-icons".makeIcon
--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

local function macro()
        local rec = vim.fn.reg_recording ()
        if rec == "" then return {} end
        local icon = icons "exe" "extension"
        return { { rec ~= "" and (icon.text.." ") or "", group = icon.hl } }
end
local function path()
        local relhead = vim.fn.fnamemodify (vim.api.nvim_buf_get_name (0), ":~:.:h")
        local arrow   = " "..Icon.Arrows.rightBig.." "
        local parts   = vim.split (relhead, "/")
        local icon    = icons "general" "directory"
        return map (parts) (function(item, i)
                return {
                        { icon.text,                   group = icon.hl },
                        { " "..item,                   group = "Comment" },
                        { i < #parts and arrow or " ", group = "Comment" } }
        end)
end
local function diagnostics()
        local counts = { error = 0, warn = 0, hint = 0 }
        map (vim.diagnostic.get (0)) (function(_)
                return case (_.severity) {
                        [1] = function() counts.error = counts.error + 1 end,
                        [2] = function() counts.warn = counts.warn + 1 end,
                        [4] = function() counts.hint = counts.hint + 1 end }
        end)
        return {
                { "[",  group = "Comment" },
                vim.g.submap == "" and (vim.g.diag and {
                        { counts.error.." ", group = "DiagnosticSignError" },
                        { counts.warn.." ",  group = "DiagnosticSignWarn" },
                        { counts.hint,       group = "DiagnosticSignHint" },
                } or { "-diag", group = "" }) or { vim.g.submap, group = "OkMsg" },
                { "] ", group = "Comment" } }
end
local function fName()
        local name = { { vim.fn.fnamemodify (vim.api.nvim_buf_get_name (0), ":t:r"), group = "Comment" } }
        if name == "" then name = { "--", group = "Comment" } end
        return {
                { name, group = "Comment" },
                vim.bo.modified and { "*", group = "Special" } or { "" },
                { " " } }
end
local function fType()
        local ft   = vim.fn.fnamemodify (vim.api.nvim_buf_get_name (0), ":e")
        local icon = icons (ft) "extension"
        return { {
                ft ~= "" and icon.text or icons "generic" "file",
                group = ft ~= "" and icon.hl or "Normal",
        } }
end

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

local function render(chunks)
        if type (chunks) == "string" then return chunks end
        local result = {}
        local function append(items)
                for _, chunk in ipairs (items) do
                        if type (chunk[1]) == "table" then
                                append (chunk)
                        else
                                local text, group = chunk[1], chunk.group
                                table.insert (result, group and group ~= "" and "%#"..group.."#"..text.."%*" or text)
                        end
                end
        end
        append (chunks)
        return table.concat (result)
end
vim.g.customStatusline = function()
        return table.concat (map {
                "%=",
                require "functions.signature".getSignatureChunks () or "",
                path (),
                diagnostics (),
                fType (),
                " ",
                fName (),
                macro () } (render))
end
-- auq "WinEnter" { callback = vim.schedule_wrap (function()
--         o.laststatus = case (bo.buftype) {
--                 [{
--                         "nofile",
--                         "prompt",
--                         "quickfix",
--                         "terminal",
--                 }] = 0,
--                 _  = 3 }
-- end) }

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
vim.o.statusline = "%!v:lua.vim.g.customStatusline()"
