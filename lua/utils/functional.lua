---@diagnostic disable: unused-vararg
---- FUNCITONS -----------------------------------------------------------------------------------------------------------------------------------------------------------------------------

local function curry(f, n)
        n = n or debug.getinfo(f, "u").nparams
        local function curried(args, count)
                return function(...)
                        local argc     = select("#", ...)
                        local new_args = { unpack(args) }
                        for i = 1, argc do
                                new_args[count + i] = select(i, ...)
                        end
                        local new_count = count + argc
                        if new_count >= n then
                                return f(unpack(new_args, 1, n))
                        end
                        return curried(new_args, new_count)
                end
        end
        return curried({}, 0)
end

local function uncurry(f)
        return function(...)
                local args = { ... }
                local result = f
                for i = 1, #args do
                        result = result(args[i])
                end
                return result
        end
end

local function revq(f, n)
        local function collect(args)
                return function(...)
                        local new_args = { unpack(args) }
                        for i = 1, select("#", ...) do
                                new_args[#new_args + 1] = select(i, ...)
                        end
                        if #new_args >= n then
                                local reversed = {}
                                for i = 1, n do
                                        reversed[i] = new_args[n - i + 1]
                                end
                                local result = f
                                for i = 1, n do
                                        result = result(reversed[i])
                                end
                                return result
                        end
                        return collect(new_args)
                end
        end
        return collect {}
end

---- PATTERN MATCHING ----------------------------------------------------------------------------------------------------------------------------------------------------------------------

---@param f function|any
---@param ... any
local function eval(f, ...)
        if type(f) ~= "function" then return function() return f end end
        local args = { ... }
        local res
        return function()
                if res == nil then res = { f(unpack(args)) } end
                return unpack(res)
        end
end

---@param f function|any
---@param ... any
local function thunk(f, ...)
        if type(f) ~= "function" then return function() return f end end
        local args = { ... }
        return function() return f(unpack(args)) end
end

---@param val any
---@param pat any
local function matches(val, pat)
        if type(pat) == "function" then return val == pat(val) end
        if type(pat) == "table" then
                for _, candidate in ipairs(pat) do
                        if matches(val, candidate) then return true end
                end
                return false
        end
        return val == pat
end

---@param act function
---@param val any
local function execute(act, val)
        if type(act) == "function" then return act(val) end
        return act
end

---@alias MatchAction any|fun(value: any): any
---@alias MatchCases table<any, MatchAction>
---@param val any
---@return fun(cases: MatchCases): any
local function match(val)
        return function(cases)
                for pat, act in pairs(cases) do
                        if pat ~= "_" and matches(val, pat) then return execute(act, val) end
                end
                if cases._ ~= nil then return execute(cases._, val) end
                return nil
        end
end

---- CONDITIONALS --------------------------------------------------------------------------------------------------------------------------------------------------------------------------

local function cond()
end

local function guard(args)
        local n = #args
        assert(n > 0, "cond requires at least one argument")
        for i = 1, n - (n % 2), 2 do
                assert(type(args[i + 1]) == "function", "cond action must be a function")
                if args[i] then return args[i + 1]() end
        end
        if n % 2 == 1 then
                assert(type(args[n]) == "function", "cond otherwise must be a function")
                return args[n]()
        end
end

local function when(condition)
        return function(val)
                if not condition then return end
                return type(val) == "function" and val() or val
        end
end

local function unless(condition)
        return function(val)
                if condition then return end
                return type(val) == "function" and val() or val
        end
end

---- LISTS ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

---@type fun(t1: table): fun(t2: table): table
local function extl(dst)
        return function(src)
                for i = 1, #src do table.insert(dst, src[i]) end
                return dst
        end
end

---@param acc table
---@param val any
local function fold(acc, val)
        local new_acc = acc
        new_acc[#new_acc + 1] = val
        return new_acc
end

---@type fun(f: function): fun(acc: table): fun(tbl: table): function
local function foldl(f)
        return function(acc)
                return function(tbl)
                        local function doStuff(i, _acc)
                                if i > #tbl then return _acc end
                                return doStuff(i + 1, f(_acc)(tbl[i]))
                        end
                        return doStuff(1, acc)
                end
        end
end

---@type fun(f: function): fun(tbl: table): table
local function map(f)
        local res = {}
        return function(t)
                for k, v in pairs(t) do res[k] = f(v) end
                return res
        end
end

---@type fun(f: function): fun(tbl: table): table
local function mapl(f)
        local res = {}
        return function(t)
                for i = 1, #t do res[i] = f(t[i]) end
                return res
        end
end

---- OPERATORS -----------------------------------------------------------------------------------------------------------------------------------------------------------------------------

---@type fun(sep: string): fun(head: string): fun(tail: string): string
local function concat(sep)
        return function(head)
                return function(tail)
                        when(head == nil)(tail)
                        return head .. sep .. tail
                end
        end
end

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
local M = {}
--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

M.lists        = {
        extl   = extl,
        map    = map,
        mapl   = mapl,
        fold   = fold,
        foldl  = foldl,
        concat = concat,
}
M.currying     = {
        revq    = revq,
        curry   = curry,
        uncurry = uncurry,
}
M.conditionals = {
        when   = when,
        unless = unless,
        guard  = guard,
        cond   = cond,
}
M.combinators  = {
        B = function(f) return function(g) return function(x) return f(g(x)) end end end,
        C = function(f) return function(x) return function(y) return f(y)(x) end end end,
        I = function(x) return x end,
        K = function(x) return function(...) return x end end,
        S = function(f) return function(g) return function(x) return f(x)(g(x)) end end end,
        W = function(f) return function(x) return f(x)(x) end end,
        Y = function(f)
                return function(...)
                        local function rec(...) return f(rec)(...) end
                        return rec(...)
                end
        end,
}
M.predicates   = {
        gt    = function(x) return function(_) return _ > x and _ end end, ---@param x number
        lt    = function(x) return function(_) return _ < x and _ end end, ---@param x number
        eq    = function(x) return function(_) return _ == x and _ end end, ---@param x number
        neq   = function(x) return function(_) return _ ~= x and _ end end, ---@param x number
        gtq   = function(x) return function(_) return _ >= x and _ end end, ---@param x number
        ltq   = function(x) return function(_) return _ <= x and _ end end, ---@param x number
        andq  = function(p) return function(_) return p[1](_) and p[2](_) end end,
        typq  = function(t) return function(x) return type(x) == t and x end end,
        tblq  = function(x) return type(x) == "table" and x end,
        numq  = function(x) return type(x) == "number" and x end,
        strq  = function(x) return type(x) == "string" and x end,
        booq  = function(x) return type(x) == "boolean" and x end,
        funq  = function(x) return type(x) == "function" and x end,
        _nilq = function(_) return _ ~= nil and _ end, ---@param _ any
        nilq  = function(_) return _ == nil and _ end, ---@param _ any
        self  = function(_) return _ end, ---@param _ any
        lower = function(_) return _:lower() end, ---@param _ string
        upper = function(_) return _:upper() end, ---@param _ string
}
M.matching     = {
        eval  = eval,
        thunk = thunk,
        match = match,
}

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

setmetatable(M, {
        __call = function(self)
                for _, group in pairs(self) do
                        if type(group) == "table" then
                                for key, value in pairs(group) do
                                        rawset(_G, key, value)
                                        -- _G[key] = value
                                end
                        end
                end
        end,
})

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
return M
