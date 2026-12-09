local T = require "utils.luq".applicator.thunk
local X = require "utils.luq".matching.predicate

local api    = vim.api
local iter   = vim.iter
local levels = vim.log.levels

local M = {}
--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

local function splitEqs(input)
        return iter (vim.split (input, "|", { trimempty = true }))
            :map (vim.trim)
            :totable ()
end

local function tokenize(met)
        return function(eq)
                eq             = eq:gsub ("%s+", "")
                local lhs, rhs = eq:match "^(.-)=(.-)$"
                local terms    = function()
                        return iter ((lhs or eq):gmatch "([+-]?)([^+-]+)")
                            :fold ({}, function(acc, sign, term)
                                    acc[#acc + 1] = (sign == "-" and "-" or "+")..term
                                    return acc
                            end)
                end
                return case (met) {
                        chars = T (iter (vim.split (eq, "")):totable ()) (),
                        sides = T { eq:match "^(.-)=(.-)$" } (),
                        terms = terms,
                        coef  = function()
                                local c = iter (terms ())
                                    :fold ({}, function(acc, _) ---@param _ string
                                            acc[#acc + 1] = tonumber (case (({ _:match "^([+-]?%d*)([a-zA-Z]*)$" })[1]) {
                                                    [X.nilq]      = acc,
                                                    [{ "", "+" }] = "1",
                                                    ["-"]         = "-1",
                                                    _             = id })
                                            return acc
                                    end)
                                if rhs then c[#c + 1] = tonumber (rhs) end
                                return c
                        end,
                        vars  = function()
                                local seen = {}
                                return iter (eq:gmatch "[a-zA-Z]+")
                                    :filter (function(var)
                                            if seen[var] then return false end
                                            seen[var] = true
                                            return true
                                    end)
                                    :totable ()
                        end }
        end
end

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

local function parse(equations)
        local parsed        = {}
        local variables_set = {}
        for _, equation in ipairs (equations) do
                equation       = equation:gsub ("|", "")
                equation       = equation:gsub ("%s+", "")
                equation       = equation:gsub ("–", "-")
                local lhs, rhs = equation:match "^(.-)=(.-)$"
                assert (lhs and rhs, "Invalid equation: "..equation)
                local rhs_value = tonumber (rhs)
                assert (rhs_value, "Invalid RHS: "..rhs)
                local coefficients = {}
                if lhs:sub (1, 1) ~= "-" and lhs:sub (1, 1) ~= "+" then
                        lhs = "+"..lhs
                end
                local pos = 1
                while pos <= #lhs do
                        local sign = lhs:sub (pos, pos)
                        assert (sign == "+" or sign == "-", "Invalid expression")
                        pos         = pos + 1
                        local start = pos
                        while pos <= #lhs do
                                local c = lhs:sub (pos, pos)
                                if c == "+" or c == "-" then break end
                                pos = pos + 1
                        end
                        local term = lhs:sub (start, pos - 1)
                        assert (term ~= "", "Empty term")
                        local coefficient, variable = term:match "^(%d*%.?%d*)([a-zA-Z]?)$"
                        assert (coefficient ~= nil, "Invalid term: "..term)
                        local value = tonumber (coefficient)
                        if variable ~= "" then
                                if coefficient == "" then value = 1 end
                                variables_set[variable] = true
                                coefficients[variable]  = (coefficients[variable] or 0) + value
                        else
                                assert (value, "Invalid constant: "..term)
                                rhs_value = rhs_value - value
                        end
                        if sign == "-" then
                                if variable ~= "" then
                                        coefficients[variable] = coefficients[variable] - 2 * value
                                else
                                        rhs_value = rhs_value + 2 * value
                                end
                        end
                end
                table.insert (parsed, { coefficients = coefficients, rhs = rhs_value })
        end
        local variables = {}
        for variable in pairs (variables_set) do
                table.insert (variables, variable)
        end
        table.sort (variables)
        local n = #variables
        assert (n > 0,        "No variables found")
        assert (#parsed == n, "System must have the same number of equations and variables")
        local matrix = {}
        for i, equation in ipairs (parsed) do
                matrix[i] = {}
                for j, variable in ipairs (variables) do
                        matrix[i][j] = equation.coefficients[variable] or 0
                end
                matrix[i][n + 1] = equation.rhs
        end
        return matrix, variables, n
end

local function partialPivot(a, n)
        local eps = 1e-12
        for i = 1, n do
                local pivot_row = i
                for j = i + 1, n do
                        if math.abs (a[j][i]) > math.abs (a[pivot_row][i]) then
                                pivot_row = j
                        end
                end
                if math.abs (a[pivot_row][i]) < eps then
                        error "Singular system: no unique solution"
                end
                if pivot_row ~= i then
                        a[i], a[pivot_row] = a[pivot_row], a[i]
                end
                for j = i + 1, n do
                        local factor = a[j][i] / a[i][i]
                        for k = i, n + 1 do
                                a[j][k] = a[j][k] - factor * a[i][k]
                        end
                end
        end
end

local function backSubstitute(a, n)
        local x = {}
        for i = n, 1, -1 do
                local sum = 0
                for j = i + 1, n do sum = sum + a[i][j] * x[j] end
                x[i] = (a[i][n + 1] - sum) / a[i][i]
        end
        return x
end

function M.solve(equations)
        -- local matrix, variables, n = parse (equations)
        local matrix    = iter (splitEqs (equations)):map (tokenize "coefs"):totable ()
        local variables = iter (splitEqs (equations))
            :map (tokenize "vars")
            :fold ({}, function(acc, vars)
                    for _, var in ipairs (vars) do
                            if not vim.tbl_contains (acc, var) then
                                    acc[#acc + 1] = var
                            end
                    end
                    return acc
            end)
        local n         = #variables
        partialPivot (matrix, n)
        local solution = backSubstitute (matrix, n)
        local result   = {}
        table.insert (result, string.rep ("-", 20))
        for i = 1, n do
                table.insert (result, string.format ("  %s = %.6f", variables[i], solution[i]))
        end
        return result
end

function M.setup()
        cmq "GaussSolve" (function(opts)
                local buf        = api.nvim_get_current_buf ()
                local start_line = opts.line1
                local end_line   = opts.line2
                if not opts.range then
                        local cursor_line = api.nvim_win_get_cursor (0)[1]
                        local function isEquation(line)
                                return line:match "=" ~= nil and line:match "%S" ~= nil
                        end
                        local total = api.nvim_buf_line_count (buf)
                        if not isEquation (api.nvim_buf_get_lines (buf, cursor_line - 1, cursor_line, false)[1]) then
                                return vim.notify ("Cursor is not on an equation", levels.WARN)
                        end
                        start_line = cursor_line
                        end_line   = cursor_line
                        while start_line > 1 do
                                local line = api.nvim_buf_get_lines (buf, start_line - 2, start_line - 1, false)[1]
                                if not isEquation (line) then break end
                                start_line = start_line - 1
                        end
                        while end_line < total do
                                local line = api.nvim_buf_get_lines (buf, end_line, end_line + 1, false)[1]
                                if not isEquation (line) then break end
                                end_line = end_line + 1
                        end
                end
                local lines      = api.nvim_buf_get_lines (buf, start_line - 1, end_line, false)
                local ok, result = pcall (M.solve, lines)
                if not ok then return vim.notify ("GaussSolve: "..tostring (result), levels.ERROR) end
                api.nvim_buf_set_lines (buf, end_line, end_line, false, result)
        end) { range = true, desc = "Solve equation system" }
end

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
return M
