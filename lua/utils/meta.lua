local X = require "utils.luq".matching.predicate
local T = require "utils.luq".applicator.thunk

local g      = vim.g
local fs     = vim.fs
local api    = vim.api
local cmd    = vim.cmd
local iter   = vim.iter
local levels = vim.log.levels

---- WIN -----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
local function winq(buf)
        return function(config)
                return api.nvim_open_win (buf, true, config or {
                        anchor   = "NW",
                        col      = 0,
                        row      = 0,
                        height   = 10,
                        border   = config.prompt and { "", " ", "", "", "", "", "", "" } or Border,
                        relative = "cursor",
                        style    = "minimal",
                        title    = "TITLE PACEHOLDER",
                        width    = 30,
                })
        end
end

local function wink(buf)
        return function(config)
                return api.nvim_open_win (buf, true, vim.tbl_extend ("keep", config or {}, {
                        anchor   = "NW",
                        col      = 0,
                        row      = 0,
                        height   = 10,
                        border   = config.prompt and { "", " ", "", "", "", "", "", "" } or Border,
                        relative = "cursor",
                        style    = "minimal",
                        title    = "TITLE PACEHOLDER",
                        width    = 30,
                }))
        end
end

---- OPTIONS -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
---@param scope "g"|"o"|"opt"
---@return fun(opt: any)
local function option(scope)
        return function(opt)
                unless (opt) ()
                vim[scope][opt[1]] = opt[2]
        end
end

---@alias Opt { [1]: vim.Option, [2]: any }
---@param scope "g"|"o"|"opt"
---@return fun(value: Opt)
local function optq(scope)
        local function step(acc)
                return function(opt)
                        when (opt == nil) (acc)
                        option (scope) { opt[1], opt[2] }
                        return step (fold { acc, opt })
                end
        end
        return step {}
end

---- HIGHLIGHT -----------------------------------------------------------------------------------------------------------------------------------------------------------------------------
---@param name string
---@return fun(opts: table|string)
local function hl(name)
        return function(opts)
                case (opts) {
                        [X.strq] = function(_) api.nvim_set_hl (0, name, { link = _ }) end,
                        [X.tblq] = function(_) api.nvim_set_hl (0, name, _) end }
        end
end

---@param name string
---@return fun(opts: table|string)
local function hlDyn(name)
        return function(opts)
                hl (name) (opts)
                auq "ColorScheme" { callback = T (hl (name)) (opts) }
        end
end

---@param prefix string
---@return fun(h: table< string|table >)
local function hlq(prefix)
        local function step(acc)
                return function(h)
                        when (h == nil) (acc)
                        hlDyn (prefix..h[1]) (h[2])
                        return step (fold { acc, h })
                end
        end
        return step {}
end

---@param link string
---@return fun(name: string|nil): fun(name: string|nil): ...
local function _linq(link)
        local function step(acc)
                return function(name)
                        when (name == nil) (acc)
                        hlDyn (name) (concat3 "" (link) "")
                        return step (fold { acc, name })
                end
        end
        return step {}
end

---- MODULES -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
---@param modname string
---@return any ...
local function safeReq(modname)
        local success, errmsg = pcall (require, modname)
        if success then return end
        local msg = ("Error loading `%s`: %s"):format (modname, errmsg)
        vim.defer_fn (T (vim.notify) (msg, levels.ERROR, { timeout = false }), 1000)
        return errmsg
end

---@alias LazyMod { [1]: vim.api.keyset.events, [2]: string|string[]? }
---@param modname string
---@return fun(lazy?: LazyMod)
local function lazyReq(modname)
        return function(lazy)
                if lazy[1] == nil then return safeReq (modname) end
                auq (lazy[1]) {
                        pattern  = lazy[2],
                        once     = true,
                        callback = T (safeReq) (modname) }
        end
end

---@alias ReqModname string|{ [1]: string, [2]: vim.api.keyset.events, [3]: string|string[] }
---@param dir string
---@return fun(modname: ReqModname)
local function req(dir)
        local function step(acc)
                return function(modname)
                        when (modname == nil) (acc)
                        lazyReq (concat3 "." (dir) (modname[1] or modname)) { modname[2], modname[3] }
                        return step (fold { acc, modname })
                end
        end
        return step {}
end

---- KEYMAP --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
---@class MyConfig.Keymap : vim.keymap.set.Opts
---@field [1] string
---@field [2] string | function
---@field mode? string | string[]
---@field ft? string | string[]
---@param keymap MyConfig.Keymap
local function keymapq(keymap)
        local mode                           = keymap.mode or "n"
        local lhs                            = keymap[1]
        local rhs                            = keymap[2]
        local opts                           = vim.deepcopy (keymap)
        opts.ft, opts.mode, opts[1], opts[2] = nil, nil, nil, nil
        local caller                         = debug.getinfo (2, "Sl")
        local source                         = fs.basename (caller.source)..":"..caller.currentline
        if keymap[3] then
                local msg = ("%s %s"):format (lhs, source)
                return vim.defer_fn (T (vim.notify) (msg, levels.WARN, { title = "Keymap with 3 args" }), 1000)
        end
        if keymap.ft then
                auq "FileType" {
                        desc     = "USER: plugin filetype-keymap",
                        pattern  = keymap.ft,
                        callback = function(ctx)
                                opts.buf = ctx.buf
                                vim.keymap.set (mode, lhs, rhs, opts)
                        end }
                return
        end
        if opts.unique == nil and opts.buf == nil then
                opts.unique = true
        end
        if pcall (vim.keymap.set, mode, lhs, rhs, opts) then return end
        local modes = type (mode) == "table"
            and table.concat (mode, ", ")
            or mode
        local msg   = ("[%s] %s %s"):format (modes, lhs, source)
        vim.defer_fn (T (vim.notify) (msg, levels.WARN, { title = "Duplicate keymap" }), 1000)
end

---@return fun(km: MyConfig.Keymap)
local function kmq()
        local function step(acc)
                return function(km)
                        when (km == nil) (acc)
                        keymapq (km)
                        return step (fold { acc, km })
                end
        end
        return step {}
end

---@param keymap MyConfig.Keymap
local function bkmq(keymap)
        keymap.buf = 0
        keymapq (keymap)
end

---@param replace string
---@return fun(replace: string)
local function bufAbbr(replace)
        return function(text) vim.keymap.set ("ia", text, replace, { buf = 0 }) end
end

---@param command string
---@return fun(fallback: string)
local function pcmd(command)
        return function(fallback)
                local ok = pcall (cmd, command) ---@diagnostic disable-line: param-type-mismatch
                if not ok then pcall (cmd, fallback) end ---@diagnostic disable-line: param-type-mismatch
        end
end

local function submap(_modes)
        local function normalize(mode) return type (mode) == "table" and mode or { mode } end
        local entry_modes = normalize (_modes)
        local function flag(value) return value == true or value == 1 end
        local function makeMapping(map, lhs) ---@param map vim.keymap.set.Opts
                return {
                        lhs     = lhs,
                        rhs     = map[2],
                        modes   = normalize (map.mode or entry_modes), ---@diagnostic disable-line: undefined-field
                        oneshot = flag (map.oneshot), ---@diagnostic disable-line: undefined-field
                        opts    = {
                                expr             = flag (map.expr),
                                nowait           = flag (map.nowait),
                                silent           = flag (map.silent),
                                noremap          = map.noremap == nil or flag (map.noremap),
                                desc             = map.desc,
                                replace_keycodes = map.replace_keycodes,
                        },
                }
        end
        local function makeMappings(keys)
                return iter (keys)
                    :map (function(map) ---@param map vim.keymap.set.Opts
                            local lhs = map[1]
                            return vim.tbl_map (function(key) return makeMapping (map, key) end, ---@diagnostic disable-line: missing-return-value
                                                type (lhs) == "table" and lhs or { lhs })
                    end)
                    :flatten ()
                    :totable ()
        end
        local function getMapping(buf, mode, lhs)
                for _, map in ipairs (api.nvim_buf_get_keymap (buf, mode)) do
                        if map.lhs == lhs then return map, true end
                end
                for _, map in ipairs (api.nvim_get_keymap (mode)) do
                        if map.lhs == lhs then return map, false end
                end
        end
        local function saveMappings(buf, mappings)
                local saved = {}
                for _, mapping in ipairs (mappings) do
                        for _, mode in ipairs (mapping.modes) do
                                saved[mode] = saved[mode] or {}
                                if saved[mode][mapping.lhs] == nil then
                                        local previous, buffer_local = getMapping (buf, mode, mapping.lhs)
                                        saved[mode][mapping.lhs]     = { map = previous, buffer_local = buffer_local }
                                end
                        end
                end
                return saved
        end
        local function restoreMapping(previous, buf)
                if not previous or not previous.map then return end
                local map = previous.map
                local rhs = map.callback or map.rhs
                if rhs == nil or rhs == "" then return end
                local opts = {
                        noremap = flag (map.noremap),
                        silent  = flag (map.silent),
                        expr    = flag (map.expr),
                        nowait  = flag (map.nowait),
                        script  = flag (map.script),
                        desc    = map.desc,
                }
                if map.replace_keycodes ~= nil then opts.replace_keycodes = flag (map.replace_keycodes) end
                if previous.buffer_local then opts.buffer = buf end
                vim.keymap.set (map.mode, map.lhs, rhs, opts)
        end
        local function installMappings(buf, mappings, exit)
                for _, mapping in ipairs (mappings) do
                        local opts  = vim.tbl_extend ("force", {}, mapping.opts)
                        opts.buffer = buf
                        local rhs   = mapping.rhs
                        if mapping.oneshot then
                                if type (rhs) == "function" then
                                        local callback = rhs
                                        rhs            = function(...)
                                                local result = callback (...)
                                                vim.schedule (exit)
                                                return result
                                        end
                                else
                                        local keys            = rhs
                                        rhs                   = function()
                                                vim.schedule (exit)
                                                return keys
                                        end
                                        opts.expr             = true
                                        opts.replace_keycodes = true
                                end
                        end
                        vim.keymap.set (mapping.modes, mapping.lhs, rhs, opts)
                end
        end
        local function cleanup(saved, mappings)
                for buf, buffer_mappings in pairs (saved) do
                        if api.nvim_buf_is_valid (buf) then
                                for _, mapping in ipairs (mappings) do
                                        pcall (vim.keymap.del, mapping.modes, mapping.lhs, { buffer = buf })
                                end
                                for _, mode_mappings in pairs (buffer_mappings) do
                                        for _, previous in pairs (mode_mappings) do
                                                restoreMapping (previous, buf)
                                        end
                                end
                        end
                end
        end
        return function(pref)
                return function(name)
                        name = name or "<Unnamed>"
                        return function(keys)
                                local mappings = makeMappings (keys)
                                local enter
                                local function updateSubmap(value)
                                        g.submap = value
                                        api.nvim_exec_autocmds ("CursorHold", {})
                                end
                                local function exit(saved)
                                        cleanup (saved, mappings)
                                        vim.keymap.set (entry_modes, pref, enter,
                                                        { silent = true, desc = name, nowait = true })
                                        updateSubmap ""
                                end
                                enter = function()
                                        local saved = {}
                                        for _, buf in ipairs (api.nvim_list_bufs ()) do
                                                if api.nvim_buf_is_loaded (buf) then
                                                        saved[buf] = saveMappings (buf, mappings)
                                                        installMappings (buf, mappings, function() exit (saved) end)
                                                end
                                        end
                                        pcall (vim.keymap.del, entry_modes, pref)
                                        pcall (vim.keymap.del, entry_modes, "<Esc>")
                                        vim.keymap.set ("n", "<Esc>", function()
                                                                exit (saved)
                                                        end, { silent = true, desc = "USER: Exit submap: "..name })
                                        updateSubmap (name)
                                end
                                vim.keymap.set (entry_modes, pref, enter, { silent = true, desc = name })
                        end
                end
        end
end

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
local M      = {}
--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
M.commands   = {
        ---@alias Cmd string|fun(args: vim.api.keyset.create_user_command.command_args)
        auq  = curry (api.nvim_create_autocmd, 2), ---@type fun(event: vim.api.keyset.events): fun(opts: vim.api.keyset.create_autocmd)
        cmq  = curry (api.nvim_create_user_command, 3), ---@type fun(name: string): fun(cmd: Cmd): fun(opts?: vim.api.keyset.user_command)
        bcmq = curry (api.nvim_buf_create_user_command, 4), ---@type fun(buf: integer): fun(name: string): fun(cmd: any): fun(opts?: vim.api.keyset.user_command)
}
M.options    = { optq = optq }
M.ui         = { wink = wink, winq = winq }
M.highlights = { hl = hl, hlDyn = hlDyn, hlq = hlq, _linq = _linq }
M.keymaps    = { submap = submap, abbr = bufAbbr, bkmq = bkmq, keymapq = keymapq, pcmd = pcmd, kmq = kmq "" } ---@diagnostic disable-line: redundant-parameter
M.modules    = { req = req, lazyReq = lazyReq, safeReq = safeReq }
setmetatable (M, {
        __call = function(self)
                for _, group in pairs (self) do
                        if type (group) == "table" then
                                iter (group):each (function(key, val) rawset (_G, key, val) end)
                        end
                end
        end,
})
--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
return M
