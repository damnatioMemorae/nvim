local fs     = vim.fs
local api    = vim.api
local cmd    = vim.cmd
local iter   = vim.iter
local levels = vim.log.levels

require "utils.luq" ()
local q = require "utils.luq".Matching.Patterns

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
                        [q.tblq] = function(_) api.nvim_set_hl (0, name, _) end,
                }
        end
end

---@param name string
---@return fun(opts: table|string)
local function hlDyn(name)
        return function(opts)
                hl (name) (opts)
                auq "ColorScheme" { callback = function() hl (name) (opts) end }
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
local function safeRequire(modname)
        local success, errmsg = pcall (require, modname)
        if success then return end
        local msg = ("Error loading `%s`: %s"):format (modname, errmsg)
        vim.defer_fn (function()
                              vim.notify (msg, levels.ERROR, { timeout = false })
                      end, 1000)
        return errmsg
end

---@alias LazyMod { [1]: vim.api.keyset.events, [2]: string|string[]? }
---@param modname string
---@return fun(lazy?: LazyMod)
local function lazyReq(modname)
        return function(lazy)
                if lazy[1] == nil then return safeRequire (modname) end
                auq (lazy[1]) {
                        pattern  = lazy[2],
                        once     = true,
                        callback = function() safeRequire (modname) end,
                }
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
                vim.defer_fn (function()
                                      local msg = ("%s %s"):format (lhs, source)
                                      vim.notify (msg, levels.WARN, { title = "Keymap with 3 args" })
                              end, 1000)
                return
        end
        if keymap.ft then
                auq "FileType" {
                        desc     = "User: plugin filetype-keymap",
                        pattern  = keymap.ft,
                        callback = function(ctx)
                                opts.buf = ctx.buf
                                vim.keymap.set (mode, lhs, rhs, opts)
                        end,
                }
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
        vim.defer_fn (function()
                              vim.notify (msg, levels.WARN, { title = "Duplicate keymap" })
                      end, 1000)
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

-- local function submode(modes)
--         return function(pref)
--                 return function(name)
--                         return function(keys)
--                                 name = name or "<Unnamed>"
--                                 local get = function(mode, lhs)
--                                         for _, map in ipairs (api.nvim_get_keymap (mode)) do
--                                                 if map.lhs == lhs then return map end
--                                         end
--                                 end
--                                 vim.keymap.set (modes, pref, function()
--                                         local old = {}
--                                         for _, map in ipairs (keys) do
--                                                 local key    = map[1]
--                                                 local action = map[2]
--                                                 old[key]     = {}
--                                                 for _, mode in ipairs (type (modes) == "table" and modes or { modes }) do
--                                                         old[key][mode] = get (mode, key)
--                                                 end
--                                                 vim.keymap.set (map.mode or "n", key, action, {
--                                                         expr    = map.expr == 1,
--                                                         nowait  = map.nowait == 1,
--                                                         silent  = map.silent == 1,
--                                                         noremap = map.noremap ~= 1,
--                                                         desc    = map.desc or "",
--                                                 })
--                                         end
--                                         vim.notify ("Entered submode: "..name, levels.WARN)
--                                         vim.keymap.del (modes, pref)
--                                         vim.keymap.set (modes, "<Esc>", function()
--                                                 for _, map in ipairs (keys) do
--                                                         local key = map[1]
--                                                         pcall (vim.keymap.del, map.mode, key)
--                                                         for mode, m in pairs (old[key]) do
--                                                                 if m then
--                                                                         vim.keymap.set (mode, key, m.callback or m.rhs, {
--                                                                                 expr    = m.expr == 1,
--                                                                                 nowait  = m.nowait == 1,
--                                                                                 silent  = m.silent == 1,
--                                                                                 noremap = m.noremap ~= 1,
--                                                                                 desc    = m.desc or "",
--                                                                         })
--                                                                 end
--                                                         end
--                                                 end
--                                                 vim.keymap.del (modes, "<Esc>")
--                                                 submode (modes) (pref) (name) (keys)
--                                                 vim.notify ("Exited submode: "..name, levels.WARN)
--                                         end)
--                                 end)
--                         end
--                 end
--         end
-- end

---@param command string
---@return fun(fallback: string)
local function pcmd(command)
        return function(fallback)
                local ok = pcall (cmd, command) ---@diagnostic disable-line: param-type-mismatch
                if not ok then pcall (cmd, fallback) end ---@diagnostic disable-line: param-type-mismatch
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
M.keymaps    = { --[[submode = submode,--]] abbr = bufAbbr, bkmq = bkmq, keymapq = keymapq, pcmd = pcmd, kmq = kmq "" } ---@diagnostic disable-line: redundant-parameter
M.modules    = { req = req, lazyReq = lazyReq, safeRequire = safeRequire }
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
