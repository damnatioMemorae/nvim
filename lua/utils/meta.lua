require "utils.luq" ()
local q = require "utils.luq".Matching.Patterns
local T = require "utils.luq".Applicators.thunk

local g      = vim.g
local fs     = vim.fs
local api    = vim.api
local cmd    = vim.cmd
local iter   = vim.iter
local levels = vim.log.levels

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
                        [q.strq] = function(_) api.nvim_set_hl (0, name, { link = _ }) end,
                        [q.tblq] = function(_) api.nvim_set_hl (0, name, _) end }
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
                        hlDyn (name) (concat "" (link) "")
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
                        lazyReq (concat "." (dir) (modname[1] or modname)) { modname[2], modname[3] }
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
                        desc     = "User: plugin filetype-keymap",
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
                vim.keymap.set (map.mode, map.lhs, rhs, opts)
        end
        return function(pref)
                return function(name)
                        return function(keys)
                                name = name or "<Unnamed>"
                                local mappings = {}
                                for _, map in ipairs (keys) do
                                        if type (map[1]) == "table" then
                                                for _, lhs in ipairs (map[1]) do
                                                        mappings[#mappings + 1] = {
                                                                lhs   = lhs,
                                                                rhs   = map[2],
                                                                modes = normalizeModes (map.mode or entry_modes),
                                                                opts  = {
                                                                        expr             = flag (map.expr),
                                                                        nowait           = flag (map.nowait),
                                                                        silent           = flag (map.silent),
                                                                        noremap          = map.noremap == nil or
                                                                            flag (map.noremap),
                                                                        desc             = map.desc,
                                                                        replace_keycodes = map.replace_keycodes,
                                                                },
                                                        }
                                                end
                                        else
                                                mappings[#mappings + 1] = {
                                                        lhs   = map[1],
                                                        rhs   = map[2],
                                                        modes = normalizeModes (map.mode or entry_modes),
                                                        opts  = {
                                                                expr             = flag (map.expr),
                                                                nowait           = flag (map.nowait),
                                                                silent           = flag (map.silent),
                                                                noremap          = map.noremap == nil or
                                                                    flag (map.noremap),
                                                                desc             = map.desc,
                                                                replace_keycodes = map.replace_keycodes,
                                                        },
                                                }
                                        end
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
                                        pcall (vim.keymap.del, entry_modes, pref)
                                        for _, map in ipairs (mappings) do
                                                local opts  = vim.tbl_extend ("force", {}, map.opts)
                                                opts.buffer = buf
                                                vim.keymap.set (map.modes, map.lhs, map.rhs, opts)
                                        end
                                        vim.keymap.set ("n", "<Esc>", function()
                                                                for _, map in ipairs (mappings) do
                                                                        pcall (vim.keymap.del, map.modes, map.lhs, {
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
                                                                pcall (vim.keymap.del, entry_modes, "<Esc>",
                                                                       { buffer = buf })
                                                                vim.keymap.set (entry_modes, pref, enter, {
                                                                        desc   = name,
                                                                        silent = true,
                                                                })
                                                                g.submode = ""
                                                                api.nvim_exec_autocmds "CursorHold"
                                                        end,
                                                        { buffer = buf, desc = "Exit submode: "..name, silent = true })
                                        g.submode = name
                                        api.nvim_exec_autocmds "CursorHold"
                                end
                                vim.keymap.set (entry_modes, pref, enter, { desc = name, silent = true })
                        end
                end
        end
end

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
local M = {}
--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

M.commands   = {
        ---@alias Cmd string|fun(args: vim.api.keyset.create_user_command.command_args)
        auq  = curry (api.nvim_create_autocmd, 2), ---@type fun(event: vim.api.keyset.events): fun(opts: vim.api.keyset.create_autocmd)
        cmq  = curry (api.nvim_create_user_command, 3), ---@type fun(name: string): fun(cmd: Cmd): fun(opts?: vim.api.keyset.user_command)
        bcmq = curry (api.nvim_buf_create_user_command, 4), ---@type fun(buf: integer): fun(name: string): fun(cmd: any): fun(opts?: vim.api.keyset.user_command)
}
M.options    = { optq = optq }
M.highlights = { hl = hl, hlDyn = hlDyn, hlq = hlq, _linq = _linq }
M.keymaps    = { submode = submode, abbr = bufAbbr, bkmq = bkmq, keymapq = keymapq, pcmd = pcmd, kmq = kmq "" } ---@diagnostic disable-line: redundant-parameter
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
