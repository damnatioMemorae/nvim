return {
        gt    = function(b) return function(a) return a > b and true or false end end,
        lt    = function(b) return function(a) return a < b and true or false end end,
        eq    = function(b) return function(a) return a == b and true or false end end,
        neq   = function(b) return function(a) return a ~= b and true or false end end,
        gtq   = function(b) return function(a) return a >= b and true or false end end,
        ltq   = function(b) return function(a) return a <= b and true or false end end,
        lower = function(_) return _:lower () end,
        upper = function(_) return _:upper () end,
        nilq  = function(_) return _ ~= nil and _ end,
        self  = function(_) return _ end,
}
