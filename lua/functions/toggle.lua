local g          = vim.g
local wo         = vim.wo
local lsp        = vim.lsp
local diagnostic = vim.diagnostic
local levels     = vim.log.levels

local misc  = Icon.Misc
local diag  = Icon.Diagnostics
local kinds = Icon.Kinds

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

local function notify(msg, state)
        local args = case (state) {
                Enabled  = { msg.."Enabled", levels.WARN },
                Disabled = { msg.."Disabled", levels.ERROR },
                _        = { msg, levels.WARN },
        }
        vim.notify (unpack (args))
end

local function toggleCodeLens()
        local loaded, _ = pcall (require, "symbol-usage")
        g.codeLens      = not g.codeLens
        local msg       = misc.reference.." ".."CodeLens - "
        if not loaded then return end
        if g.codeLens then
                _.toggle_globally ()
                _.refresh ()
                notify (msg, "Enabled")
                return
        end
        _.toggle_globally ()
        _.refresh ()
        notify (msg, "Disabled")
end
local function toggleInlayHints()
        local loaded, endhints = pcall (require, "lsp-endhints")
        g.inlayHints           = not g.inlayHints
        local msg              = kinds.Parameter.." ".."Inlay Hints - "
        if not loaded then return end
        if g.inlayHints then
                endhints.enable ()
                lsp.inlay_hint.enable (g.inlayHints)
                notify (msg, "Enabled")
                return
        end
        endhints.disable ()
        lsp.inlay_hint.enable (g.inlayHints)
        notify (msg, "Disabled")
end
local function toggleIndentLines()
        local loaded, ibl = pcall (require, "ibl")
        g.indentLines     = not g.indentLines
        local msg         = misc.verticalBar.." ".."Indent Lines - "
        if not loaded then return end
        if g.indentLines then
                ibl.update { enabled = g.indentLines }
                notify (msg, "Enabled")
                return
        end
        ibl.update { enabled = g.indentLines }
        notify (msg, "Disabled")
end
local function toggleDiagnostics()
        local loaded, diagnostics = pcall (require, "tiny-inline-diagnostic")
        g.conceal = not g.conceal
        local msg = diag.ERROR.." ".."Diagnostics - "
        if not loaded then return end
        if g.conceal then
                diagnostics.enable ()
                diagnostic.enable (g.conceal)
                notify (msg, "Enabled")
                return
        end
        diagnostics.disable ()
        diagnostic.enable (g.conceal)
        notify (msg, "Disabled")
end
local function toggleAutoHover()
        g.autoHover = not g.autoHover
        local msg = kinds.Parameter.." ".."Auto Hover - "
        if g.autoHover then
                notify (msg, "Enabled")
                return
        end
        notify (msg, "Disabled")
end
local function toggleConcealLvl()
        local msg = diag.ERROR.." ".."Conceal Level - "
        wo.conceallevel = wo.conceallevel == 0 and 2 or 0
        vim.notify (msg..wo.conceallevel, levels.WARN)
end
local function toggleListMode()
        case (g.quickfix_mode) {
                [{ "quickfix", "c" }] = function()
                        g.quickfix_mode = "l"
                        vim.notify ("list: loclist", levels.WARN)
                end,
                [{ "loclist", "l" }]  = function()
                        g.quickfix_mode = "c"
                        vim.notify ("list: quickfix", levels.WARN)
                end,
        }
end
local function toggleFoldMode()
        case (g.fold_mode) {
                rec = function()
                        g.fold_mode = "one"
                        vim.notify ("fold: single", levels.WARN)
                end,
                one = function()
                        g.fold_mode = "rec"
                        vim.notify ("fold: recursive", levels.WARN)
                end,
        }
end
local function toggleAll()
        vim.schedule (function()
                Toggle:codeLens ()
                Toggle:inlayHints ()
                Toggle:indentLines ()
                Toggle:diagnostics ()
        end)
end

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
_G.Toggle = {
        all         = toggleAll,
        autoHover   = toggleAutoHover,
        codeLens    = toggleCodeLens,
        concealLvl  = toggleConcealLvl,
        diagnostics = toggleDiagnostics,
        foldMode    = toggleFoldMode,
        indentLines = toggleIndentLines,
        inlayHints  = toggleInlayHints,
        qfMode      = toggleListMode,
}
