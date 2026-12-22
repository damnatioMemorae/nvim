---- FUNCTIONS -----------------------------------------------------------------------------------------------------------------------------------------------------------------------------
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

---@param f function
---@return fun(x: any, y: any): fun(y: any, x: any)
local function flipq(f)
        return function(a) return function(b) return f (b) (a) end end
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

---- APPLICATOR ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------
---@alias Applicand function|any
---@param f Applicand
local function memo(f)
        if type (f) ~= "function" then return function() return f end end
        local cached = false
        local res
        return function(...)
                if not cached then
                        res    = { f (...) }
                        cached = true
                end
                return unpack (res)
        end
end

local function tmemo(f)
        return setmetatable ({}, {
                __index = function(self, k)
                        local v = f (k)
                        self[k] = v
                        return v;
                end,
        })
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
local function guard(branches)
        for _, branch in ipairs (branches) do
                if type (branch) == "table" and branch[1] then
                        local x = branch[2]
                        if type (x) == "function" then return x () end
                        return x
                end
                if type (branch) ~= "table" then
                        local x = branch
                        if type (x) == "function" then return x () end
                        return x
                end
        end
end

---@alias MatchAction any|fun(value: any): any
---@alias MatchCases table<any, MatchAction>
---@param val MatchAction
---@return fun(cases: MatchCases): any
local function case(val)
        local function execute(action, value)
                if type (action) == "function" then return action (value) end
                return action
        end
        local function matches(value, pattern)
                if type (pattern) == "function" then return value == pattern (value) end
                if type (pattern) == "table" then
                        for _, candidate in ipairs (pattern) do
                                if matches (value, candidate) then return true end
                        end
                        return false
                end
                return value == pattern
        end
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

---- LIST ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
---@param _ table
---@return any
local function head(_)
        return _[1]
end

---@param _ table
---@return table
local function tail(_)
        local res = _
        table.remove (res, 1)
        return res
end

---@param _ table
---@return table
local function init(_)
        local res = _
        table.remove (res, #res)
        return res
end

---@param _ table
---@return any
local function last(_)
        return _[#_]
end

---@param _ any
---@return fun(t: table):table
local function append(_)
        return function(t)
                local res = t
                table.insert (t, _)
                return res
        end
end

---@param a number
---@param b number
---@return table
local function range(a, b)
        local res = {}
        for i = a, b do
                table.insert (res, i)
        end
        return res
end

---@param f number
---@return fun(a: number, b: number): table
local function rangeWith(f)
        local res = {}
        return function(a, b)
                for i = a, b do
                        table.insert (res, f (i))
                end
                return res
        end
end

---@param _ any
---@return table
local function double(_)
        return { _, _ }
end

---@param t table
---@return number
local function len(t)
        return #t
end

---@param t table
---@return table
local function toList(t)
        local keys = {}
        for k in pairs (t) do
                keys[#keys + 1] = k
        end
        table.sort (keys)
        local result = {}
        for _, k in ipairs (keys) do
                result[#result + 1] = t[k]
        end
        return result
end

---@param head string
---@return fun(head: string): string|table?
local function concat2(head)
        return function(_tail)
                if head == nil then return _tail end
                if _tail == nil then return head end
                if  type (head) == "string"
                and type (_tail) == "string" then
                        return head.._tail
                end
                if  type (head) == "table"
                and type (_tail) == "table" then
                        local acc = {}
                        for _, v in ipairs (head) do acc[#acc + 1] = v end
                        for _, v in ipairs (_tail) do acc[#acc + 1] = v end
                        return acc
                end
        end
end

---@param sep string
---@return fun(head: string): fun(tail: string): string
local function concat3(sep)
        return function(head)
                return function(_tail)
                        if head == nil then return _tail end
                        if _tail == nil then return head end
                        if  type (head) == "string"
                        and type (sep) == "string"
                        and type (_tail) == "string" then
                                return head..sep.._tail
                        end
                        if  type (head) == "table"
                        and type (sep) == "table"
                        and type (_tail) == "table" then
                                local acc = {}
                                for _, v in ipairs (head) do acc[#acc + 1] = v end
                                for _, v in ipairs (sep) do acc[#acc + 1] = v end
                                for _, v in ipairs (_tail) do acc[#acc + 1] = v end
                                return acc
                        end
                end
        end
end

---@param list table
---@return table
local function rev(list)
        local result = {}
        for i = #list, 1, -1 do result[#result + 1] = list[i] end
        return result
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

---@generic K
---@generic V
---@generic R
---@param xs table<K, V>
---@return fun(value: V): R
local function map(xs)
        return function(f)
                local acc = {}
                for i, v in ipairs (xs) do acc[i] = f (v, i) end
                return acc
        end
end

---@generic K
---@generic V
---@generic R
---@param xs table<K, V>
---@return fun(value: V): R
local function foreach(xs)
        return function(f)
                for i, v in ipairs (xs) do xs[i] = f (v, i) end
                return xs
        end
end

---@param acc table
---@return fun(val: table): table
local function fold(acc)
        return function(val)
                local res     = acc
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

---@generic T
---@generic U
---@param xs T[]
---@return fun(ys: U[]): {T: U}[]
local function zip(xs)
        return function(ys)
                local acc = {}
                for i = 1, math.min (#xs, #ys) do acc[i] = { xs[i], ys[i] } end
                return acc
        end
end

---@generic T
---@generic U
---@generic R
---@param f fun(x: T, y: U): R
---@return fun(xs: T[]) fun(ys: U[]): R[]
local function zipWith(f)
        return function(xs)
                return function(ys)
                        local acc = {}
                        for i = 1, math.min (#xs, #ys) do acc[i] = f (xs[i], ys[i]) end
                        return acc
                end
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

local predicate = {
        self  = function(_) return _ end,
        lower = function(_) return _:lower () end,
        upper = function(_) return _:upper () end,
        pairq = function(x) return (type (x) == "table" and #x == 2) and x end,
        _nilq = function(_) return _ ~= nil and _ end,
        nilq  = function(_) return _ == nil and _ end,
        tblq  = function(x) return type (x) == "table" and x end,
        numq  = function(x) return type (x) == "number" and x end,
        strq  = function(x) return type (x) == "string" and x end,
        booq  = function(x) return type (x) == "boolean" and x end,
        funq  = function(x) return type (x) == "function" and x end,
        typq  = function(t) return function(x) return type (x) == t and x end end,
        lenq  = function(_) return function(x) return #x == _ and x end end,
        eq    = function(x) return function(_) return _ == x and _ end end,
        gt    = function(x) return function(_) return _ > x and _ end end,
        lt    = function(x) return function(_) return _ < x and _ end end,
        bt    = function(x) return function(_) return #_ > x and #_ end end,
        neq   = function(x) return function(_) return _ ~= x and _ end end,
        gtq   = function(x) return function(_) return _ >= x and _ end end,
        ltq   = function(x) return function(_) return _ <= x and _ end end,
        btq   = function(x) return function(_) return #_ >= x and #_ end end,
}

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
local M       = {}
--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
M.func        = {
        dual  = dual,
        id    = id,
        const = const,
        flip  = flip,
        flipq = flipq,
        same  = same,
        fix   = fix,
}
M.list        = {
        append    = append,
        init      = init,
        double    = double,
        len       = len,
        tail      = tail,
        range     = range,
        rangeWith = rangeWith,
        toList    = toList,
        rev       = rev,
        foreach   = foreach,
        head      = head,
        last      = last,
        concat3   = concat3,
        concat2   = concat2,
        extl      = extl,
        fold      = fold,
        foldl     = foldl,
        iterate   = iterate,
        map       = map,
        zip       = zip,
        zipWith   = zipWith,
}
M.currying    = {
        curry   = curry,
        uncurry = uncurry,
}
M.conditional = {
        when   = when,
        unless = unless,
        guard  = guard,
}
M.combinator  = {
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
M.applicator  = {
        T     = thunk,
        thunk = thunk,
        tmemo = tmemo,
        memo  = memo,
}
M.matching    = {
        case      = case,
        predicate = predicate,
        X         = predicate,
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
