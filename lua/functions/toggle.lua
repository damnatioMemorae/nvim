local function notify(msg, state)
        local args = case (state) {
                Enabled  = { msg.."Enabled", vim.log.levels.WARN },
                Disabled = { msg.."Disabled", vim.log.levels.ERROR },
                _        = { msg, vim.log.levels.WARN } }
        vim.notify (unpack (args))
end

local function toggleCodeLens()
        local loaded, _ = pcall (require, "symbol-usage")
        vim.g.codeLens  = not vim.g.codeLens
        local msg       = Icon.Misc.reference.." ".."CodeLens - "
        if not loaded then return end
        if vim.g.codeLens then
                _.toggle_globally ()
                _.refresh ()
                return notify (msg, "Enabled")
        end
        _.toggle_globally ()
        _.refresh ()
        notify (msg, "Disabled")
end
local function toggleInlayHints()
        local loaded, endhints = pcall (require, "lsp-endhints")
        vim.g.inlayHints       = not vim.g.inlayHints
        local msg              = Icon.Kinds.Parameter.." ".."Inlay Hints - "
        if not loaded then return end
        if vim.g.inlayHints then
                endhints.enable ()
                vim.lsp.inlay_hint.enable (vim.g.inlayHints)
                return notify (msg, "Enabled")
        end
        endhints.disable ()
        vim.lsp.inlay_hint.enable (vim.g.inlayHints)
        notify (msg, "Disabled")
end
local function toggleIndentLines()
        local loaded, ibl = pcall (require, "ibl")
        vim.g.indentLines = not vim.g.indentLines
        local msg         = Icon.Misc.verticalBar.." ".."Indent Lines - "
        if not loaded then return end
        if vim.g.indentLines then
                ibl.update { enabled = vim.g.indentLines }
                return notify (msg, "Enabled")
        end
        ibl.update { enabled = vim.g.indentLines }
        notify (msg, "Disabled")
end
local function toggleDiagnostics()
        local loaded, diagnostics = pcall (require, "tiny-inline-diagnostic")
        vim.g.diag = not vim.g.diag
        -- local msg = diag.ERROR.." ".."Diagnostics - "
        if not loaded then return end
        if vim.g.diag then
                diagnostics.enable ()
                vim.diagnostic.enable (vim.g.diag)
                -- notify (msg, "Enabled")
                return
        end
        diagnostics.disable ()
        vim.diagnostic.enable (vim.g.diag)
        -- notify (msg, "Disabled")
end
local function toggleAutoHover()
        vim.g.autoHover = not vim.g.autoHover
        local msg = Icon.Kinds.Parameter.." ".."Auto Hover - "
        if vim.g.autoHover then
                return notify (msg, "Enabled")
        end
        notify (msg, "Disabled")
end
local function toggleConcealLvl()
        local msg = Icon.Diagnostics.ERROR.." ".."Conceal Level - "
        vim.wo.conceallevel = vim.wo.conceallevel == 0 and 2 or 0
        vim.notify (msg..vim.wo.conceallevel, vim.log.levels.WARN)
end
local function toggleListMode()
        case (vim.g.quickfix_mode) {
                [{ "quickfix", "c" }] = function()
                        vim.g.quickfix_mode = "l"
                        vim.notify ("list: loclist", vim.log.levels.WARN)
                end,
                [{ "loclist", "l" }]  = function()
                        vim.g.quickfix_mode = "c"
                        vim.notify ("list: quickfix", vim.log.levels.WARN)
                end }
end
local function toggleFoldMode()
        case (vim.g.fold_mode) {
                rec = function()
                        vim.g.fold_mode = "one"
                        vim.notify ("fold: single", vim.log.levels.WARN)
                end,
                one = function()
                        vim.g.fold_mode = "rec"
                        vim.notify ("fold: recursive", vim.log.levels.WARN)
                end }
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
