local T = require "utils.luq".Applicators.thunk

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

local refactor = function(_) return require "refactoring"[_] () end
local nx       = { "n", "x" }
local r        = T (refactor)
submode { "n", "x" } "<LocalLeader>z" "Refactoring" {
        { "i", r "inline_var",     expr = true, mode = nx },
        { "I", r "inline_func",    expr = true, mode = nx },
        { "e", r "extract_var",    expr = true, mode = nx },
        { "E", r "extract_func",   expr = true, mode = nx },
        { "m", r "select_refactor" } }

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
return {
        "ThePrimeagen/refactoring.nvim",
        dependencies = { "lewis6991/async.nvim" },
        opts         = {
                prompt_func_return_type = {
                        go   = true,
                        cpp  = true,
                        c    = true,
                        java = true,
                        h    = false,
                        hpp  = false,
                        cxx  = false,
                },
                prompt_func_param_type  = {
                        go   = true,
                        cpp  = true,
                        c    = true,
                        java = true,
                        h    = false,
                        hpp  = false,
                        cxx  = false,
                },
                printf_statements       = { cpp = { 'std::cout << "%s" << "\\n";' } },
                print_var_statements    = { cpp = { 'std::cout << "%s" << %s << "\\n";' } },
                show_success_message    = true,
        },
}
