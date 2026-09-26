local fn  = vim.fn
local api = vim.api
local cmd = vim.cmd
local lsp = vim.lsp

local p = require "utils.functional".predicates

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

local M = {
        _lspsig_exists = false,
        _lspsig_count  = 0,
        _lspsig_last   = nil,
}

linq
""
    { "Eldoc", "Normal" }
    { "EldocCur", "identifier" }

local function nvimEchoNoHitenter(chunks, history, opts)
        local len     = 0
        local maxw    = fn.winwidth(0) - 12
        local chunks2 = {}
        for _, v in ipairs(chunks) do
                table.insert(chunks2, v)
                if len + v[1]:len() > maxw then
                        v[1] = v[1]:sub(1, maxw - len)
                        break
                end
                len = len + v[1]:len()
        end
        api.nvim_echo(chunks2, history, opts)
end

local function eldocUpdate()
        local function signatureHandler(err, result, ctx, config)
                M._lspsig_count = M._lspsig_count + 1
                M._lspsig_last  = {
                        err    = err,
                        result = result,
                        ctx    = ctx,
                        config = config,
                }
                if err ~= nil or result == nil or result.signatures == nil or result.signatures[1] == nil then
                        if M._lspsig_exists then cmd "echo ''" end
                        M._lspsig_exists = false
                        return
                end
                local act_sig    = math.max(0, result.activeSignature or 0)
                local sig        = result.signatures[1 + act_sig]
                local sig_lbl    = sig.label
                local params     = sig.parameters
                local act_par    = sig.activeParameter or result.activeParameter
                M._lspsig_exists = true
                if act_par == nil then act_par = 0 end
                if (not params) or #params == 0 or #params <= act_par then
                        local chunks = { { " ", "None" }, { sig_lbl, "LspSig" } }
                        nvimEchoNoHitenter(chunks, true, {})
                        return
                end
                local toks = {}
                local function addTok(tok) table.insert(toks, tok) end
                match(params[1 + act_par].label) {
                        [p.typq "table"] = function()
                                addTok { "prefix", sig_lbl:sub(1, params[1].label[1]) }
                                for i, par in ipairs(params) do
                                        if i >= 2 then
                                                addTok { "delim", sig_lbl:sub(params[i - 1].label[2] + 1, par.label[1]) }
                                        end
                                        addTok { i == 1 + act_par and "paramAct"
                                        or "param", sig_lbl:sub(par.label[1] + 1, par.label[2]) }
                                end
                                addTok { "suffix", sig_lbl:sub(params[#params].label[2] + 1) }
                        end,
                        _                = function()
                                local s = 1
                                local se_prev
                                for i = 1, #params do
                                        local par_lbl = params[i].label
                                        local ss, se  = sig_lbl:find(par_lbl, s, true)
                                        if not ss then error("param " .. par_lbl .. " not found") end
                                        match(i) {
                                                [1] = function() addTok { "prefix", sig_lbl:sub(1, ss - 1) } end,
                                                _   = function() addTok { "delim", sig_lbl:sub(se_prev + 1, ss - 1) } end,
                                        }
                                        addTok { i == 1 + act_par and "paramAct" or "param", par_lbl }
                                        match(i) {
                                                [#params] = function() addTok { "suffix", sig_lbl:sub(se + 1) } end,
                                        }
                                        s       = ss
                                        se_prev = se
                                end
                        end,
                }
                local maxw        = (fn.winwidth(0) - 12) + 5
                local sig_lbl_len = sig_lbl:len()
                for i = #toks, 1, -1 do
                        if sig_lbl_len < maxw then break end
                        local tok  = toks[i]
                        local type = tok[1]
                        local text = tok[2]
                        match(type) {
                                [{ "param", "paramAct" }] = function()
                                        local colon_idx = text:find ":"
                                        if colon_idx then
                                                tok[2]      = text:sub(1, colon_idx - 1)
                                                sig_lbl_len = sig_lbl_len - (text:len() - colon_idx + 1)
                                        end
                                end,
                        }
                end
                local chunks = { { " ", "None" } }
                for _, tok in ipairs(toks) do
                        local type   = tok[1]
                        local insert = function(_) return table.insert(chunks, { tok[2], _ }) end
                        match(type) {
                                [{ "prefix", "delim", "suffix" }] = insert "None",
                                param                             = insert "Eldoc",
                                paramAct                          = insert "EldocCur",
                                -- _                                 = function(_) print("invalid type", _) end,
                        }
                end
                nvimEchoNoHitenter(chunks, true, {})
        end
        local has_provider = false
        for _, client in pairs(lsp.get_clients { bufnr = 0 }) do
                if client.server_capabilities.signatureHelpProvider then
                        has_provider = true
                        break
                end
        end
        if not has_provider then return end
        local util = require "vim.lsp.util"
        lsp.buf_request(0, "textDocument/signatureHelp", util.make_position_params(0, "utf-8"), signatureHandler)
end

auq { "CursorHoldI", "CursorHold", "InsertEnter" } { callback = eldocUpdate }

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
return M
