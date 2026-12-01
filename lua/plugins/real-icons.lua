local fn   = vim.fn
local fs   = vim.fs
local iter = vim.iter

local function genOverrides()
        local path = fn.stdpath "config".."/icons"
        return iter (fs.dir (path))
            :fold ({}, function(acc, dir)
                    local dir_path = path.."/"..dir
                    acc[dir]       = iter (fs.dir (dir_path))
                        :fold ({}, function(files, file) ---@param file string
                                files[file:gsub ("%.svg$", "")] = dir_path.."/"..file
                                return files
                        end)
                    return acc
            end)
end

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
return {
        "Mirsmog/real-icons.nvim",
        event      = "BufReadPost",
        opts       = {
                pack         = "datapack",
                overrides    = genOverrides (),
                packs        = { datapack = { type = "vscode", path = fn.expand "~/.vscode-oss/extensions/superant.mc-dp-icons-4.0.2-universal/" } },
                size         = { cols = 2, rows = 1, pixels = 128, padding = 6, trim = true },
                integrations = {
                        oil           = false,
                        fzf_lua       = false,
                        snacks_picker = true,
                },
        },
        makeIcon   = function(type)
                return function(category)
                        local i = require "real-icons".segment (category, type)
                        return { text = i.text, hl = i.hl }
                end
        end,
        renderIcon = function(buf, row, col, icon)
                return require "real-icons".render (buf, row, col, icon) or nil
        end,
}
