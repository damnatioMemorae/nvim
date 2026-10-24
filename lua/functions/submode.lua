local api    = vim.api
local keymap = vim.keymap
local levels = vim.log.levels

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

local function submode(modes)
        local function normalizeModes(mode)
                if type (mode) == "table" then return mode end
                return { mode }
        end
        local entry_modes = normalizeModes (modes)
        local function flag(value)
                return value == true or value == 1
        end
        local function getMapping(buf, mode, lhs)
                for _, map in ipairs (api.nvim_buf_get_keymap (buf, mode)) do
                        if map.lhs == lhs then return map, true end
                end
                for _, map in ipairs (api.nvim_get_keymap (mode)) do
                        if map.lhs == lhs then return map, false end
                end
        end
        local function restoreMapping(map, bufLocal, buf)
                local rhs = map.callback or map.rhs
                if rhs == nil or rhs == "" then return end
                local opts = {
                        noremap = map.noremap == 1,
                        silent  = map.silent == 1,
                        expr    = map.expr == 1,
                        nowait  = map.nowait == 1,
                        script  = map.script == 1,
                        desc    = map.desc,
                }
                if map.replace_keycodes ~= nil then
                        opts.replace_keycodes = map.replace_keycodes == 1
                end
                if bufLocal then opts.buffer = buf end
                keymap.set (map.mode, map.lhs, rhs, opts)
        end
        return function(pref)
                return function(name)
                        return function(keys)
                                name = name or "<Unnamed>"
                                local mappings = {}
                                for _, map in ipairs (keys) do
                                        mappings[#mappings + 1] = {
                                                lhs   = map[1],
                                                rhs   = map[2],
                                                modes = normalizeModes (map.mode or entry_modes),
                                                opts  = {
                                                        expr             = flag (map.expr),
                                                        nowait           = flag (map.nowait),
                                                        silent           = flag (map.silent),
                                                        noremap          = map.noremap == nil or flag (map.noremap),
                                                        desc             = map.desc,
                                                        replace_keycodes = map.replace_keycodes,
                                                },
                                        }
                                end
                                local enter
                                enter = function()
                                        local buf   = api.nvim_get_current_buf ()
                                        local saved = {}
                                        for _, map in ipairs (mappings) do
                                                for _, mode in ipairs (map.modes) do
                                                        saved[mode] = saved[mode] or {}
                                                        if saved[mode][map.lhs] == nil then
                                                                local previous, buf_local =
                                                                    getMapping (buf, mode, map.lhs)
                                                                saved[mode][map.lhs] = {
                                                                        map       = previous,
                                                                        buf_local = buf_local,
                                                                }
                                                        end
                                                end
                                        end
                                        pcall (keymap.del, entry_modes, pref)
                                        for _, map in ipairs (mappings) do
                                                local opts  = vim.tbl_extend ("force", {}, map.opts)
                                                opts.buffer = buf
                                                keymap.set (map.modes, map.lhs, map.rhs, opts)
                                        end
                                        keymap.set (entry_modes, "<Esc>", function()
                                                            for _, map in ipairs (mappings) do
                                                                    pcall (keymap.del, map.modes, map.lhs, {
                                                                            buffer = buf,
                                                                    })
                                                            end
                                                            for _mode, mode_maps in pairs (saved) do
                                                                    for _lhs, previous in pairs (mode_maps) do
                                                                            if previous.map then
                                                                                    restoreMapping (
                                                                                            previous.map,
                                                                                            previous.buf_local,
                                                                                            buf
                                                                                    )
                                                                            end
                                                                    end
                                                            end
                                                            pcall (keymap.del, entry_modes, "<Esc>", { buffer = buf })
                                                            keymap.set (entry_modes, pref, enter, {
                                                                    desc   = name,
                                                                    silent = true,
                                                            })
                                                            vim.notify ("Exited submode["..name.."]", levels.WARN)
                                                    end, { buffer = buf, desc = "Exit submode: "..name, silent = true })
                                        vim.notify ("Entered submode["..name.."]", levels.WARN)
                                end
                                keymap.set (entry_modes, pref, enter, { desc = name, silent = true })
                        end
                end
        end
end

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
_G.submode = submode
