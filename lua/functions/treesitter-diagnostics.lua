local api  = vim.api
local bo   = vim.bo
local diag = vim.diagnostic
local ts   = vim.treesitter

local error_query = ts.query.parse ("query", "[(ERROR)(MISSING)] @a")
local namespace   = api.nvim_create_namespace "treesitter.diagnostics"

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

--- @param ctx vim.api.keyset.create_autocmd.callback_args
local function diagnose(ctx)
        if not diag.is_enabled { bufnr = ctx.buf } then return end
        if bo[ctx.buf].buftype ~= "" then return end
        local parser = ts.get_parser (ctx.buf, nil, { error = false })
        if not parser then return end
        local diagnostics = {}
        local function makeDiagnostic(node, ltree)
                local parent = node:parent ()
                if parent and parent:type () == "ERROR" and parent:range () == node:range () then
                        return
                end
                local lnum, col, end_lnum, end_col = node:range ()
                if end_lnum > lnum then
                        end_lnum, end_col = lnum + 1, 0
                end
                local previous = node:prev_sibling ()
                local message  = node:missing ()
                    and ("missing `%s`"):format (node:type ())
                    or "error"
                if previous and previous:type () ~= "ERROR" then
                        local previous_type = previous:named ()
                            and previous:type ()
                            or ("`%s`"):format (previous:type ())
                        message             = ("%s after %s"):format (message, previous_type)
                end
                if parent and parent:type () ~= "ERROR" and (not previous or previous:type () ~= parent:type ()) then
                        message = ("%s in %s"):format (message, parent:type ())
                end
                return {
                        source    = "treesitter",
                        lnum      = lnum,
                        end_lnum  = end_lnum,
                        col       = col,
                        end_col   = end_col,
                        message   = message,
                        code      = ("%s-syntax"):format (ltree:lang ()),
                        bufnr     = ctx.buf,
                        namespace = namespace,
                        severity  = diag.severity.ERROR,
                }
        end
        parser:parse (false, function(_, trees)
                if not trees then return end
                parser:for_each_tree (function(tree, ltree)
                        if ltree:lang () == "comment" or ltree:lang () == "markdown" then return end
                        for _, node in error_query:iter_captures (tree:root (), ctx.buf) do
                                local diagnostic = makeDiagnostic (node, ltree)
                                if diagnostic then
                                        diagnostics[#diagnostics + 1] = diagnostic
                                end
                        end
                end)
        end)
        diag.set (namespace, ctx.buf, diagnostics)
end

auq { "FileType", "TextChanged", "InsertLeave" } {
        desc     = "User: Treesitter diagnostics",
        group    = api.nvim_create_augroup ("editor.treesitter-diagnostics", { clear = true }),
        callback = vim.schedule_wrap (diagnose),
}
