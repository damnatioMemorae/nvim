local function getActiveHlsClients(bufnr)
        return vim.lsp.get_clients { bufnr = bufnr, name = "hls" }
end

local function getEvalCommandLenses(bufnr, excludeLines)
        excludeLines = excludeLines or {}
        local eval_cmd_lenses = {}
        for _, result in ipairs (vim.lsp.codelens.get { bufnr = bufnr }) do
                local lens = result.lens
                if lens.command.command:match "evalCommand" and not vim.tbl_contains (excludeLines, lens.range.start.line) then
                        table.insert (eval_cmd_lenses, 1, lens)
                end
        end
        return eval_cmd_lenses
end

local function go(client, bufnr, lens, excludeLines)
        local command = lens.command
        client.request_sync ("workspace/executeCommand", command, 1000, bufnr)
        excludeLines[#excludeLines + 1] = lens.range.start.line
        local new_lenses = getEvalCommandLenses (bufnr, excludeLines)
        if #new_lenses > 0 then go (client, bufnr, new_lenses[1], excludeLines) end
end

local function all(bufnr)
        bufnr = bufnr or vim.api.nvim_win_get_buf (0)
        local clients = getActiveHlsClients (bufnr)
        if not clients or #clients == 0 then
                vim.notify ("No haskell-tools LSP client attached.", vim.log.levels.ERROR)
                return
        end
        local client = clients[1]
        local lenses = getEvalCommandLenses (bufnr)
        if #lenses > 0 then go (client, bufnr, lenses[1], {}) end
end

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
return {
        cmd          = { "haskell-language-server-wrapper", "--lsp" },
        filetypes    = { "haskell", "lhaskell", "cabal", "cabalproject" },
        settings     = {
                haskell = {
                        -- formattingProvider      = "stylish-haskell",
                        -- cabalFormattingProvider = "cabalfmt",
                        maxCompletions    = 40,
                        checkProject      = true,
                        checkParents      = "AlwaysCheck",
                        componentsLoading = "whole-project",
                        plugins           = {
                                alternateNumberFormat                   = { globalOn = true, codeActionsOn = true },
                                callHierarchy                           = { globalOn = true, callHierarchy = true },
                                changeTypeSignature                     = { globalOn = true, codeActionsOn = true },
                                class                                   = { globalOn = true, codeActionsOn = true, codeLensOn = true },
                                eval                                    = { globalOn = true, codeActionsOn = true, config = { diff = true, exception = true } },
                                explicitFixity                          = { globalOn = true },
                                gadt                                    = { globalOn = true, codeActionsOn = true },
                                ["ghcide-completions"]                  = { globalOn = true, config = { autoExtendOn = true, snippetsOn = true } },
                                ["ghcide-type-lenses"]                  = { globalOn = true, config = { mode = "diagnostics" } },
                                ["ghcide-hover-and-symbols"]            = { globalOn = true, hoverOn = true, symbolsOn = true },
                                ["ghcide-code-actions-bindings"]        = { globalOn = true },
                                ["ghcide-code-actions-fill-holes"]      = { globalOn = true },
                                ["ghcide-code-actions-type-signatures"] = { globalOn = true },
                                ["ghcide-code-actions-imports-exports"] = { globalOn = true },
                                haddockComments                         = { globalOn = true },
                                signatureHelp                           = { globalOn = true },
                                notes                                   = { globalOn = true },
                                caseSplit                               = { globalOn = true },
                                stan                                    = { globalOn = true },
                                cabal                                   = { globalOn = true, codeActionsOn = true },
                                explicitImports                         = { globalOn = true, codeActionsOn = true },
                                explicitRecordFields                    = { globalOn = true, codeActionsOn = true },
                                hlint                                   = { globalOn = true, codeActionsOn = true, diagnosticsOn = true },
                                refactor                                = { globalOn = true, codeActionsOn = true, diagnosticsOn = true },
                                importLens                              = { globalOn = true, codeActionsOn = true, codeLensOn = true },
                                moduleName                              = { globalOn = true, codeActionsOn = true },
                                pragmas                                 = { globalOn = true, codeActionsOn = true, completionOn = true },
                                qualifyImportedNames                    = { globalOn = true, codeActionsOn = true },
                                refineImports                           = { globalOn = true, codeActionsOn = true, codeLensOn = true },
                                rename                                  = { globalOn = true, config = { crossModule = true } },
                                retrie                                  = { globalOn = true },
                                splice                                  = { globalOn = true, codeActionsOn = true },
                                tactics                                 = {
                                        globalOn      = true,
                                        codeActionsOn = true,
                                        codeLensOn    = true,
                                        config        = {
                                                auto_gas             = 4,
                                                hole_severity        = nil,
                                                max_use_ctor_actions = 5,
                                                proofstate_styling   = true,
                                                timeout_duration     = 2,
                                        },
                                        hoverOn       = true,
                                },
                        },
                },
        },
        capabilities = vim.lsp.protocol.make_client_capabilities (),
        on_attach    = function(_, _, _) end,
}
