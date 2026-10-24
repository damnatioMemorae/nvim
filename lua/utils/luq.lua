---- FUNCTIONS -----------------------------------------------------------------------------------------------------------------------------------------------------------------------------

-- local function val(x)
--         return setmetatable({ value = x }, { __pow = function(a, f) return val(f(a.value)) end })
-- end

---@param f function
---@param n integer
local function curry(f, n)
        n = n or debug.getinfo (f, "u").nparams
        local function curried(args, count)
                return function(...)
                        local argc     = select ("#", ...)
                        local new_args = { unpack (args) }
                        for i = 1, argc do
                                new_args[count + i] = select (i, ...)
                        end
                        local new_count = count + argc
                        if new_count >= n then
                                return f (unpack (new_args, 1, n))
                        end
                        return curried (new_args, new_count)
                end
        end
        return curried ({}, 0)
end

---@param f function
local function uncurry(f)
        return function(...)
                local args   = { ... }
                local result = f
                for i = 1, #args do
                        result = result (args[i])
                end
                return result
        end
end

---@param f function
---@param n integer
local function revq(f, n)
        local function collect(args)
                return function(...)
                        local new_args = { unpack (args) }
                        for i = 1, select ("#", ...) do
                                new_args[#new_args + 1] = select (i, ...)
                        end
                        if #new_args >= n then
                                local reversed = {}
                                for i = 1, n do
                                        reversed[i] = new_args[n - i + 1]
                                end
                                local result = f
                                for i = 1, n do
                                        result = result (reversed[i])
                                end
                                return result
                        end
                        return collect (new_args)
                end
        end
        return collect {}
end

---@param x any
---@return any
local function id(x)
        return x
end

---@param x any
---@return fun(_: any): x: any
local function const(x)
        return function(_) return x end
end

---@param f function
---@return fun(x: any, y: any): fun(y: any, x: any)
local function flip(f)
        return function(x, y) return f (y, x) end
end

---@param op function
---@param f function
---@return fun(x: any, y: any)
local function same(op, f)
        return function(x, y)
                return op (f (x), f (y))
        end
end

---@param f function
---@return any
function fix(f)
        local function x(...) return f (x) (...) end
        return x
end

---@param f function
local function dual(f)
        local function wrap(fun)
                return setmetatable ({}, {
                        __call  = function(_, x) return fun (x) end,
                        __index = function(_, x) return fun (x) end,
                })
        end
        return wrap (f)
end

---- APPLICATORS ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------

---@alias Applicand function|any
---@param f Applicand
local function eval(f)
        if type (f) ~= "function" then return function() return f end end
        return function(...)
                local res
                local args = { ... }
                if res == nil then res = { f (unpack (args)) } end
                return unpack (res)
        end
end

---@param f Applicand
---@return fun(...: any): any
local function thunk(f)
        if type (f) ~= "function" then return function() return f end end
        return function(...)
                local args = { ... }
                return function() return f (unpack (args)) end
        end
end

---- PATTERN MATCHING ----------------------------------------------------------------------------------------------------------------------------------------------------------------------

---@param act function
---@return any
local function execute(act, val)
        if type (act) == "function" then return act (val) end
        return act
end

---@param val any
---@param pat any
---@return any
local function matches(val, pat)
        if type (pat) == "function" then return val == pat (val) end
        if type (pat) == "table" then
                for _, candidate in ipairs (pat) do
                        if matches (val, candidate) then return true end
                end
                return false
        end
        return val == pat
end

---@alias MatchAction any|fun(value: any): any
---@alias MatchCases table<any, MatchAction>
---@param val MatchAction
---@return fun(cases: MatchCases): any
local function case(val)
        return function(cases)
                for pat, act in pairs (cases) do
                        if pat ~= "_" and matches (val, pat) then return execute (act, val) end
                end
                if cases._ ~= nil then return execute (cases._, val) end
                return nil
        end
end

---- CONDITIONALS --------------------------------------------------------------------------------------------------------------------------------------------------------------------------

---@param condition boolean
---@return fun(val: any): any
local function when(condition)
        return function(val)
                if not condition then return end
                return type (val) == "function" and val () or val
        end
end

---@param condition boolean
---@return fun(val: any): any
local function unless(condition)
        return function(val)
                if condition then return end
                return type (val) == "function" and val () or val
        end
end

local function cond(branches)
        for _, branch in ipairs (branches) do
                if branch[1] then
                        local fn = branch[2]
                        if type (fn) == "function" then
                                fn ()
                                return
                        end
                        return fn
                end
        end
end

local function guard(args)
        local n = #args
        assert (n > 0, "cond requires at least one argument")
        for i = 1, n - (n % 2), 2 do
                assert (type (args[i + 1]) == "function", "cond action must be a function")
                if args[i] then return args[i + 1] () end
        end
        if n % 2 == 1 then
                assert (type (args[n]) == "function", "cond otherwise must be a function")
                return args[n] ()
        end
end

---- LISTS ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

---@param _ table
---@return any
local function fst(_)
        return _[1]
end

---@param _ table
---@return any
local function lst(_)
        return _[#_]
end

---@param sep string
---@return fun(head: string): fun(tail: string): string
local function concat(sep)
        return function(head)
                return function(tail)
                        if head == nil then return tail end
                        return head..sep..tail
                end
        end
end

---@param f function
---@param x any
local function iterate(f, x)
        return coroutine.wrap (function()
                while true do
                        coroutine.yield (x)
                        x = f (x)
                end
        end)
end

---@param f function
---@return fun(xs: table): table
local function mapl(f)
        return function(xs)
                local res = {}
                for i = 1, #xs do res[i] = f (xs[i]) end
                return res
        end
end

---@param f function
---@return fun(xs: table): table
local function map(f)
        return function(xs)
                local res = {}
                for k, v in pairs (xs) do res[k] = f (v) end
                return res
        end
end

---@param acc table
---@return fun(val: table): table
local function fold(acc)
        return function(val)
                local res = acc
                res[#res + 1] = val
                return res
        end
end

---@param f function
---@return fun(acc: table): fun(xs: table): table
local function foldl(f)
        return function(acc)
                return function(xs)
                        local res = { acc }
                        for _, x in ipairs (xs) do
                                acc = f (acc, x)
                                res[#res + 1] = acc
                        end
                        return res
                end
        end
end

---@param xs table
---@return fun(ys: table): table
local function zip(xs)
        return function(ys)
                local res = {}
                for i = 1, math.min (#xs, #ys) do
                        res[i] = { xs[i], ys[i] }
                end
                return res
        end
end

---@param dst table
---@return fun(src: table): table
local function extl(dst)
        return function(src)
                for i = 1, #src do table.insert (dst, src[i]) end
                return dst
        end
end

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
local M = {}
--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

M.Functions    = {
        dual  = dual,
        id    = id,
        const = const,
        flip  = flip,
        same  = same,
        fix   = fix,
}
M.Lists        = {
        fst     = fst,
        lst     = lst,
        concat  = concat,
        extl    = extl,
        fold    = fold,
        foldl   = foldl,
        iterate = iterate,
        map     = map,
        mapl    = mapl,
        zip     = zip,
}
M.Currying     = {
        revq    = revq,
        curry   = curry,
        uncurry = uncurry,
}
M.Conditionals = {
        when   = when,
        unless = unless,
        guard  = guard,
        cond   = cond,
}
M.Combinators  = {
        I = function(x) return x end,
        C = function(f) return function(x) return function(y) return f (y) (x) end end end,
        B = function(f) return function(g) return function(x) return f (g (x)) end end end,
        S = function(f) return function(g) return function(x) return f (x) (g (x)) end end end,
        W = function(f) return function(x) return f (x) (x) end end,
        K = function(x) return function(...) return x end end, ---@diagnostic disable-line: unused-vararg
        Y = function(f)
                return (function(x) return f (function(...) return x (x) (...) end) end) (function(x)
                        return f (function(...) return x (x) (...) end)
                end)
        end,
        Z = function(f)
                return (function(x) return f (function(v) return x (x) (v) end) end) (function(x)
                        return f (function(v) return x (x) (v) end)
                end)
        end,
}
M.Applicators  = {
        eval  = eval,
        thunk = thunk,
}
M.Matching     = {
        case     = case,
        Patterns = {
                allof = function() end,
                same  = function() end,
                self  = function(_) return _ end,
                lower = function(_) return _:lower () end, ---@param _ string
                upper = function(_) return _:upper () end, ---@param _ string
                _nilq = function(_) return _ ~= nil and _ end,
                nilq  = function(_) return _ == nil and _ end,
                tblq  = function(x) return type (x) == "table" and x end,
                numq  = function(x) return type (x) == "number" and x end,
                strq  = function(x) return type (x) == "string" and x end,
                booq  = function(x) return type (x) == "boolean" and x end,
                funq  = function(x) return type (x) == "function" and x end,
                typq  = function(t) return function(x) return type (x) == t and x end end,
                andq  = function(p) return function(_) return p[1] (_) and p[2] (_) end end,
                gt    = function(x) return function(_) if type (_) == "number" then return _ > x and _ end end end, ---@param x number
                bt    = function(x) return function(_) if type (_) == "number" then return #_ > x and #_ end end end, ---@param x number
                lt    = function(x) return function(_) if type (_) == "number" then return _ < x and _ end end end, ---@param x number
                eq    = function(x) return function(_) if type (_) == "number" then return _ == x and _ end end end, ---@param x number
                neq   = function(x) return function(_) if type (_) == "number" then return _ ~= x and _ end end end, ---@param x number
                gtq   = function(x) return function(_) if type (_) == "number" then return _ >= x and _ end end end, ---@param x number
                ltq   = function(x) return function(_) if type (_) == "number" then return _ <= x and _ end end end, ---@param x number
        },
}
setmetatable (M, {
        __call = function(self)
                for _, group in pairs (self) do
                        if type (group) == "table" then
                                for key, val in pairs (group) do
                                        rawset (_G, key, val)
                                end
                        end
                end
        end,
})

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
return M
