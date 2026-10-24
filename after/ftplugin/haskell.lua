local o      = vim.o
local bo     = vim.bo
local fn     = vim.fn
local api    = vim.api
local lsp    = vim.lsp
local net    = vim.net
local json   = vim.json
local levels = vim.log.levels
lsp.enable "hls"

local q = Patterns
local T = require "utils.luq".Applicators.thunk

---- ABBR ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

local lamb = abbr "\\"
lamb "la"
lamb "lb"
lamb "ll"

---- HOOGLE --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

local close_events = { "ModeChanged", "CursorMoved", "CursorMovedI", "InsertCharPre", "BufLeave", "WinLeave" }
local function openFloat(lines, config)
        config             = case (config) {
                tray     = {
                        close_events = {},
                        relative     = "editor",
                        offset_y     = o.lines,
                        offset_x     = o.columns,
                },
                [q.tblq] = id,
                _        = {},
        }
        local buf, win     = lsp.util.open_floating_preview (lines, "haskell", vim.tbl_extend ("keep", config, {
                title        = "Hoogle",
                title_pos    = "right",
                focusable    = true,
                close_events = close_events,
                border       = Border.Default.Normal,
                max_width    = math.floor (o.columns * 0.7),
                max_height   = 15,
                anchor_bias  = "above",
                relative     = "cursor",
        }))
        bo[buf].filetype   = "haskell"
        bo[buf].modifiable = false
        return win, buf
end

local function hoogle(config)
        local sym = fn.expand "<cword>"
        local url = "https://hoogle.haskell.org/?mode=json&hoogle="..vim.uri_encode (sym)
        return net.request ("GET", url, {}, function(err, res)
                if err then
                        vim.schedule (T (vim.notify) (tostring (err), levels.ERROR))
                        return
                end
                local ok, results = pcall (json.decode, res.body)
                if not ok then
                        vim.schedule (T (vim.notify) ("Failed to parse Hoogle response", levels.ERROR))
                        return
                end
                if not results or not results[1] then
                        vim.schedule (T (vim.notify) ("No Hoogle results for "..sym))
                        return
                end
                local item    = results[1].item or ""
                item          = item:gsub ("<[^>]+>", "")
                item          = item:gsub ("&gt", ">")
                    :gsub ("&lt", "<")
                    :gsub ("&amp", "&")
                    :gsub ("&quot", '"')
                    :gsub ("&&39", "'")
                local mod     = results[1].module
                local modname = mod and mod.name or ""
                vim.schedule (function()
                        local lines = { item }
                        if modname ~= "" then
                                table.insert (lines, "")
                                table.insert (lines, "Module: "..modname)
                        end
                        local win = openFloat (lines, config)
                        auq { "CursorMoved", "CursorMovedI" } { callback = function()
                                if api.nvim_win_is_valid (win) then api.nvim_win_close (win, true) end
                        end }
                end)
        end)
end

---- KEYMAPS -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

bkmq { "J", hoogle }
-- bkmq { "J", T (hoogle) "tray" }
