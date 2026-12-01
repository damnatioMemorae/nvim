local X = require "utils.luq".matching.predicate

local cmd  = vim.cmd
local lsp  = vim.lsp
local iter = vim.iter
--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

local function getActiveParamIndex(_signature)
        local line          = vim.api.nvim_get_current_line ()
        local col           = vim.api.nvim_win_get_cursor (0)[2]
        local before_cursor = line:sub (1, col)
        local open_paren    = before_cursor:match ".*()%("
        if not open_paren then return 0 end
        local args  = before_cursor:sub (open_paren + 1)
        local depth = 0
        local count = 0
        for char in args:gmatch "." do
                case (char) {
                        [{ "(", "[", "{" }] = function() depth = depth + 1 end,
                        [{ ")", "]", "}" }] = function() depth = depth - 1 end,
                        [","]               = function() if depth == 0 then count = count + 1 end end }
        end
        return count
end

local function getParamLabel(param, sig)
        return case (param.label) {
                [X.strq] = id,
                [X.tblq] = function(_) return sig.label:sub (_[1] + 1, _[2]) end } or ""
end

local function signatureToChunks(sig)
        local active_param = getActiveParamIndex (sig.label)
        local chunks       = {}
        local name         = sig.label:match "([%w_%.:~<>]+)%s*%("
        if name then table.insert (chunks, { name, group = "Function" }) end
        local params = sig.parameters
        if not params then
                params = {}
                for par in sig.label:match "%((.*)%)":gmatch "[^,]+" do
                        table.insert (params, { label = par })
                end
        end
        table.insert (chunks, { "(", group = "Delimiter" })
        for i, param in ipairs (params) do
                local group = "Dimmed"
                if i - 1 == active_param then
                        group = "LspSignatureActiveParameter"
                end
                table.insert (chunks, { getParamLabel (param, sig), group = group })
                if i ~= #params then
                        table.insert (chunks, { ", ", group = "Delimiter" })
                end
        end
        table.insert (chunks, { ") ", group = "Delimiter" })
        return chunks or {}
end

local signature_chunks = {}
local function updateSignature(buf)
        local params = lsp.util.make_position_params (0, "utf-8")
        iter ((lsp.get_clients { bufnr = buf }))
            :filter (function(client) return client:supports_method "textDocument/hover" end)
            :map ((function(client)
                    client:request ("textDocument/signatureHelp", params, function(err, result)
                                            if err or not result or not result.signatures[1] then
                                                    signature_chunks = {}
                                                    cmd "redrawstatus"
                                                    return
                                            end
                                            signature_chunks = signatureToChunks (result.signatures[1])
                                            cmd "redrawstatus"
                                    end, buf)
            end))
end

local function getSignatureChunks()
        return unpack (signature_chunks)
end

auq { "LspAttach", "CursorMoved", "InsertCharPre", "TextChangedI" } { callback = function(ctx) updateSignature (ctx.buf) end }

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
return { getSignatureChunks = getSignatureChunks }
