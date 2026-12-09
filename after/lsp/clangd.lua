local T = require "utils.luq".applicator.thunk

local g      = vim.g
local fn     = vim.fn
local uv     = vim.uv
local api    = vim.api
local cmd    = vim.cmd
local lsp    = vim.lsp
local levels = vim.log.levels
local tokens = vim.lsp.semantic_tokens

g.procs = tonumber (case (uv.os_uname ().sysname) {
        Linux  = T (fn.system) { "nproc" },
        Darwin = T (fn.system) { "sysctl", "-n", "hw.logicalcpus" },
        _      = "2" }) - 1

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

local function sourceHeader(bufnr, client)
        local method_name = "textDocument/switchSourceHeader"
        if not client or not client:supports_method (method_name) then
                return vim.notify (("method %s is not supported by any servers active on the current buffer"):format (
                        method_name))
        end
        local params = lsp.util.make_text_document_params (bufnr)
        client:request (method_name, params, function(err, result)
                                if err then error (tostring (err)) end
                                if not result then
                                        return vim.notify "corresponding file cannot be determined"
                                end
                                cmd.edit (vim.uri.to_fname (result))
                        end, bufnr)
end

local function symbolInfo(bufnr, client)
        local method_name = "textDocument/symbolInfo"
        if not client or not client:supports_method (method_name) then
                return vim.notify ("Clangd client not found", levels.ERROR)
        end
        local win    = api.nvim_get_current_win ()
        local params = lsp.util.make_position_params (win, client.offset_encoding)
        client:request (method_name, params, function(err, res)
                                if err or #res == 0 then return end
                                local container = string.format ("container: %s", res[1].containerName)
                                local name      = string.format ("name: %s", res[1].name)
                                lsp.util.open_floating_preview ({ name, container }, "", {
                                        anchor_bias = "below",
                                        border      = Border.Default.Normal,
                                        height      = 2,
                                        width       = math.max (string.len (name), string.len (container)),
                                        focusable   = false,
                                        focus       = false,
                                        title       = "",
                                })
                        end, bufnr)
end

local LspTokenUpdate = auq "LspTokenUpdate"
local function semanticTokens()
        LspTokenUpdate {
                callback = function(ctx)
                        local token     = ctx.data.token
                        local type      = token.type
                        local modifiers = token.modifiers
                        if  type == "variable"
                        and modifiers.globalScope
                        and not modifiers.readonly
                        and not modifiers.defaultLibrary
                        then
                                tokens.highlight_token (token, ctx.buf, ctx.data.client_id, "varGlobScope")
                        end
                end,
        }
        LspTokenUpdate {
                callback = function(ctx)
                        local token     = ctx.data.token
                        local type      = token.type
                        local modifiers = token.modifiers
                        if  type == "variable"
                        and modifiers.functionScope
                        and not modifiers.readonly
                        then
                                tokens.highlight_token (token, ctx.buf, ctx.data.client_id, "varFuncScope")
                        end
                end,
        }
        LspTokenUpdate {
                callback = function(ctx)
                        local token     = ctx.data.token
                        local type      = token.type
                        local modifiers = token.modifiers
                        if  type == "constructor"
                        and modifiers.identifier
                        and not modifiers.readonly
                        then
                                tokens.highlight_token (token, ctx.buf, ctx.data.client_id, "varClassScope")
                        end
                end,
        }
        LspTokenUpdate {
                callback = function(ctx)
                        local token     = ctx.data.token
                        local type      = token.type
                        local modifiers = token.modifiers
                        if  type == "cppType"
                        and modifiers.identifier
                        and not modifiers.readonly
                        then
                                tokens.highlight_token (token, ctx.buf, ctx.data.client_id, "LspInlayHint")
                        end
                end,
        }
end

local command = {
        "clangd",
        "--j="..tostring (g.procs - 1),
        "--all-scopes-completion=true",
        "--background-index",
        "--background-index-priority=background",
        "--clang-tidy",
        "--completion-parse=always",
        "--completion-style=detailed",
        "--fallback-style=llvm",
        "--function-arg-placeholders=0",
        "--header-insertion-decorators",
        "--header-insertion=iwyu",
        "--import-insertions",
        "--limit-references=0",
        "--log=verbose",
        "--malloc-trim",
        "--parse-forwarding-functions",
        "--pch-storage=memory",
        "--ranking-model=heuristics",
        "--rename-file-limit=0",
}

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
---@type vim.lsp.Config
return {
        cmd             = command,
        filetypes       = { "c", "cpp" },
        root_markers    = {
                "build.ninja",
                ".clangd",
                ".clang-format",
                ".clang-tidy",
                "compile_commands.json",
                "compile_flags.txt",
                "config.h.in",
                "configure.ac",
                "configure.in",
                ".git",
                "Makefile",
                "meson.build",
                "meson_options.txt",
        },
        get_language_id = function(_, ftype)
                local t = { objc = "objective-c", objcpp = "objective-cpp", cuda = "cuda-cpp" }
                return t[ftype] or ftype
        end,
        settings        = {
                clangd = {
                        InlayHints         = {
                                Designators    = true,
                                Enabled        = true,
                                ParameterNames = true,
                                DeducedTypes   = true,
                        },
                        Completion         = { AllScopes = true, ArgumentLists = "Delimiters" },
                        CompileFlags       = { Add = "-Iinclude" },
                        usePlaceholders    = true,
                        completeUnimported = true,
                        clangdFileStatus   = true,
                        fallbackFlags      = { "-std=c++23" },
                },
        },
        capabilities    = {
                textDocument   = { completion = { editsNearCursor = true } },
                offsetEncoding = { "utf-8", "utf-16" },
                semanticTokens = { multilineTokenSupport = true },
        },
        on_init         = function(client, initResult)
                if initResult.offsetEncoding then ---@diagnostic disable-line: undefined-field
                        client.offset_encoding = initResult.offsetEncoding ---@diagnostic disable-line: undefined-field
                end
        end,
        on_attach       = function(client, buf)
                bcmq (buf) "ClangdSourceHeader" (T (sourceHeader) (buf, client)) { desc = "Switch source/header" }
                bcmq (buf) "ClangdSymbolInfo" (T (symbolInfo) (buf, client)) { desc = "Show symbol info" }
                semanticTokens ()
        end,
}
