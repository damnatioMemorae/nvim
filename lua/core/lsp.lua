local nano = require "functions.nano-plugins"
---- DIAGNOSTICS ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------
vim.diagnostic.config {
        signs            = {
                text  = {
                        [vim.diagnostic.severity.ERROR] = "",
                        [vim.diagnostic.severity.WARN]  = "",
                        [vim.diagnostic.severity.INFO]  = "",
                        [vim.diagnostic.severity.HINT]  = "",
                },
                numhl = {
                        [vim.diagnostic.severity.ERROR] = "DiagnosticVirtualTextError",
                        [vim.diagnostic.severity.WARN]  = "DiagnosticVirtualTextWarn",
                        [vim.diagnostic.severity.INFO]  = "DiagnosticVirtualTextInfo",
                        [vim.diagnostic.severity.HINT]  = "DiagnosticVirtualTextHint",
                },
        },
        virtual_text     = { source = false, current_line = nil },
        update_in_insert = false,
        severity_sort    = true,
}

---- HANDLERS ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
local OriginalRenameHandler             = vim.lsp.handlers["textDocument/rename"]
vim.lsp.handlers["textDocument/rename"] = function(err, result, ctx, config)
        OriginalRenameHandler (err, result, ctx, config)
        if err or not result then return end
        local changed_files, change_count = {}, 0
        if result.changes then
                changed_files = map (vim.tbl_keys (result.changes)) (function(_)
                        return "- "..vim.fs.basename (vim.uri.to_fname (_))
                end)
                change_count  = vim.iter (result.changes):fold (0, function(sum, _, ch)
                        return sum + #(ch.edits or ch)
                end)
        elseif result.documentChanges then
                changed_files = map (result.documentChanges) (function(_)
                        local uri   = _.textDocument and _.textDocument.uri or _.newUri
                        local extra = _.kind == "rename" and " (renamed)" or ""
                        return "* "..vim.fs.basename (vim.uri.to_fname (uri))..extra
                end)
                change_count  = vim.iter (result.documentChanges):fold (0, function(sum, ch)
                        return sum + (ch.edits and #ch.edits or 1)
                end)
        end
        assert (change_count > 0, "Unknown form of changes reported by LSP.")
        local s   = change_count > 1 and "s" or ""
        local msg = ("[%d] change%s"):format (change_count, s)
        if #changed_files > 1 then
                local file_list = table.concat (changed_files, "\n")
                msg             = ("%s in [%d] files\n%s"):format (msg, #changed_files, file_list ())
        end
        vim.notify (msg, vim.log.levels.WARN, { title = "Renamed with LSP" })
        if #changed_files > 1 then vim.cmd "silent! wall" end
end

---- POPUP ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
local orig_hover           = vim.lsp.buf.hover
local orig_signature       = vim.lsp.buf.signature_help
local orig_open_float      = vim.diagnostic.open_float
vim.lsp.buf.hover          = T (orig_hover) {
        border      = Border.Default.Normal,
        title       = "",
        title_pos   = "left",
        anchor_bias = "above",
        relative    = "cursor",
        -- relative     = "editor",
        -- offset_x     = o.columns,
        -- offset_y     = o.lines,
        wrap        = true,
        max_height  = math.floor (vim.o.lines * 0.5),
        max_width   = math.floor (vim.o.columns * 0.5),
}
vim.lsp.buf.signature_help = T (orig_signature) {
        close_events = { "ModeChanged", "CursorMoved", "CursorMovedI", "InsertCharPre", "BufLeave", "WinLeave" },
        border       = Border.Default.Normal,
        title        = "",
        title_pos    = "left",
        anchor_bias  = "above",
        relative     = "cursor",
        height       = 1,
        wrap         = true,
        max_height   = math.floor (vim.o.lines * 0.5),
        max_width    = math.floor (vim.o.columns * 0.5),
}
vim.diagnostic.open_float  = T (orig_open_float) {
        anchor_bias   = "below",
        border        = Border.Default.Normal,
        title         = "",
        title_pos     = "left",
        scope         = "cursor",
        severity_sort = true,
        source        = true,
}

---- FUNCITONS -----------------------------------------------------------------------------------------------------------------------------------------------------------------------------
local augroup = vim.api.nvim_create_augroup

---@param client vim.lsp.Client
---@param _group string
---@param bufnr integer
---@param debounce integer
local function compDoc(client, _group, bufnr, debounce) ---@diagnostic disable-line: unused-local
        local timer = vim.uv.new_timer () ---@cast timer uv.uv_timer_t
        if not timer then vim.notify ("Cannot create timer", vim.log.levels.ERROR) end
        auq "CompleteChanged" {
                desc     = "LSP completion documentation",
                buffer   = bufnr,
                group    = augroup ("LSP completion", { clear = true }),
                callback = function()
                        timer:stop ()
                        local client_id = vim.tbl_get (vim.v.completed_item, "user_data", "nvim", "lsp", "client_id")
                        if client_id ~= client.id then return end
                        local item = vim.tbl_get (vim.v.completed_item, "user_data", "nvim", "lsp", "completion_item")
                        if not item then return end
                        local complete_info = vim.fn.complete_info { "selected" }
                        if vim.tbl_isempty (complete_info) then return end
                        local aboba = function(err, result)
                                if err ~= nil then return end
                                local docs = vim.tbl_get (result, "documentation", "value")
                                if not docs then return end
                                local wininfo = vim.api.nvim__complete_set (complete_info.selected, { info = docs })
                                if vim.tbl_isempty (wininfo) or not vim.api.nvim_win_is_valid (wininfo.winid) then return end
                                local doc_win = wininfo.winid
                                local doc_buf = wininfo.bufnr
                                vim.api.nvim_win_set_config (doc_win, {
                                        border = "single",
                                        height = 15,
                                        width  = 60,
                                })
                                vim.wo[doc_win].wrap          = true
                                vim.wo[doc_win].conceallevel  = 2
                                vim.wo[doc_win].concealcursor = "niv"
                                vim.wo[doc_win].winhighlight  = "Normal:PmenuDoc"
                                vim.bo[doc_win].syntax        = "markdown"
                                vim.treesitter.start (doc_buf, "markdown")
                        end
                        timer:start (debounce, 0, vim.schedule_wrap (function()
                                client:request (vim.lsp.protocol.Methods.completionItem_resolve, item, aboba, bufnr)
                        end))
                end }
end

---@alias LspHandler fun(client: vim.lsp.Client, buf: number)
---@type LspHandler
local function autoHover(client, buf)
        auq "CursorHold" {
                desc     = "USER: Show LSP hover doc automatically",
                group    = augroup ("LSP auto hover", { clear = true }),
                pattern  = "*",
                callback = function()
                        if not vim.g.autoHover then return end
                        local has_hover_provider = false
                        if vim.g.inlayHints and client:supports_method "textDocument/hover" then
                                has_hover_provider = true
                        end
                        if not has_hover_provider then return end
                        local params = vim.lsp.util.make_position_params (0, "utf-32")
                        client:request ("textDocument/hover", params, function(err, result, _, _)
                                                if err or not result or not result.contents then return end
                                                local lines = vim.lsp.util.convert_input_to_markdown_lines (result
                                                        .contents)
                                                if vim.tbl_isempty (lines) then return end
                                                vim.lsp.util.open_floating_preview (lines, "markdown", {
                                                        anchor_bias = "above",
                                                        relative    = "editor",
                                                        offset_x    = vim.o.columns,
                                                        offset_y    = vim.o.lines,
                                                        border      = Border.Default.Normal,
                                                })
                                        end, buf)
                end }
end

---@type LspHandler
local function completion(client, buf)
        local lsp_abbr_hl = {
                Enum       = "@enum",
                EnumMember = "@enum",
                Field      = "Identifier",
                Function   = "Function",
                Keyword    = "Keyword",
                Property   = "Identifier",
                Snippet    = "Keyword",
                Text       = "String",
                Variable   = "Label",
        }
        local lsp_kind_hl = {
                Enum       = "@enum",
                EnumMember = "String",
                Field      = "Identifier",
                Function   = "Function",
                Keyword    = "QfText",
                Property   = "Identifier",
                Snippet    = "QfText",
                Text       = "QfText",
                Variable   = "Label",
        }
        if client:supports_method "textDocument/completion" and not pcall (require, "blink.cmp") then
                vim.o.autocomplete  = true
                vim.o.completeopt   = "fuzzy,menuone,noinsert,noselect,popup"
                vim.o.pummaxwidth   = 80
                vim.o.complete      = "o,.,w,b,u,f,t,i,d"
                vim.o.previewheight = 3
                vim.lsp.completion.enable (true, client.id, buf, {
                        autotrigger = false,
                        convert     = function(item)
                                return {
                                        abbr         = Icon.Kinds
                                            [vim.lsp.protocol.CompletionItemKind[item.kind or "Text"]],
                                        abbr_hlgroup = lsp_abbr_hl
                                            [vim.lsp.protocol.CompletionItemKind[item.kind or "Text"]],
                                        kind         = item.label:gsub ("%b()", "") or "",
                                        kind_hlgroup = lsp_kind_hl
                                            [vim.lsp.protocol.CompletionItemKind[item.kind or "Text"]],
                                        menu         = "",
                                }
                        end,
                })
                -- compDoc(client, _compdoc_augroup(), buf, 0)
        end
end

---@type LspHandler
local function inlayHints(client, buf)
        if vim.fn.has "nvim-0.10" == 1 and vim.g.inlayHints and client:supports_method "textDocument/inlayHint" then
                auq { "CursorHold", "CursorMoved" } {
                        desc     = "USER: LSP inlay hints",
                        group    = augroup ("LSP inlay hints", { clear = false }),
                        buffer   = buf,
                        callback = T (vim.lsp.inlay_hint.enable) (false) }
        end
end

---@type LspHandler
local function documentColor(client, buf)
        if vim.fn.has "nvim-0.12" == 1 and client:supports_method "textDocument/documentColor" then
                auq { "CursorHold", "CursorMoved" } {
                        desc     = "USER: LSP document color",
                        group    = augroup ("LSP document color", { clear = true }),
                        buffer   = buf,
                        -- callback = T (lsp.document_color.enable) (true, nil, { style = "background" }),
                        callback = T (vim.lsp.document_color.enable) (false) }
        end
end

---@type LspHandler
local function documentHighlight(client, buf)
        if vim.fn.mode () ~= "i" and vim.fn.has "nvim-0.11" == 1 and client:supports_method ("textDocument/documentHighlight", 0) then
                auq "CursorMoved" {
                        desc     = "USER: LSP Highlight symbol under cursor",
                        group    = augroup ("LSP document highlight", { clear = true }),
                        buffer   = buf,
                        callback = function()
                                local timer = vim.uv.new_timer () ---@cast timer uv.uv_timer_t
                                timer:start (400, 0, vim.schedule_wrap (function()
                                        local row, col  = unpack (vim.api.nvim_win_get_cursor (0))
                                        local node      = vim.treesitter.get_node { pos = { row - 1, col } }
                                        local in_string = false
                                        while node do
                                                if node:type () == "string" or node:type () == "string_content" then
                                                        in_string = true
                                                        break
                                                end
                                                node = node:parent ()
                                        end
                                        vim.lsp.buf.clear_references ()
                                        if not in_string then vim.lsp.buf.document_highlight () end
                                end))
                        end }
        end
end

---@type LspHandler
local function onTypeFormat(client, buf) ---@diagnostic disable-line: unused-local
        if vim.fn.has "nvim-0.11" == 1 and client:supports_method ("textDocument/documentHighlight", 0) then
                auq "CursorMoved" {
                        desc     = "USER: LSP format while typing",
                        group    = augroup ("LSP detatch", { clear = true }),
                        buffer   = buf,
                        callback = T (vim.lsp.on_type_formatting.enable) (true, { lient_id = client }) }
        end
end

---- SETUP ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
local funcs = {
        autoHover         = autoHover,
        completion        = completion,
        documentColor     = documentColor,
        documentHighlight = documentHighlight,
        inlayHints        = inlayHints,
}
local opts  = {
        completion        = false,
        inlayHints        = false,
        documentColor     = true,
        documentHighlight = true,
        autoHover         = true,
}

auq "LspAttach" {
        desc     = "LSP stuff",
        group    = augroup ("LSP", { clear = true }),
        callback = function(ctx)
                local client = assert (vim.lsp.get_client_by_id (ctx.data.client_id))
                vim.iter (opts):each (function(func, enabled) if enabled then funcs[func] (client, ctx.buf) end end)
        end }

---- KEYMAPS -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

kmq
{ "<leader>ok", Toggle.autoHover, desc = "USER: Auto Hover Toggle" }
    { "J", vim.lsp.buf.signature_help, desc = "USER: Signature Help" }
    { "K", vim.lsp.buf.hover, desc = "USER: Hover Documentation", unique = false }
    { "<M-j>", T (nano.scrollLspOrOtherWin) (5), desc = "USER: Scroll other win" }
    { "<M-k>", T (nano.scrollLspOrOtherWin) (-5), desc = "USER: Scroll other win" }
    { "<leader>d", vim.diagnostic.setloclist, desc = "USER: Diagnostic loclist" }
    { "<leader>D", vim.diagnostic.setqflist, desc = "USER: Diagnostic quickfix" }
    { "<LocalLeader>s", vim.diagnostic.open_float, desc = "USER: Diagnostics open float" }
    { "<LocalLeader>m", nano.camelSnakeLspRename, desc = "USER: LSP rename: camel/snake" }
    { "<LocalLeader>f", "gF", desc = ("USER: LSP Goto ").."File" }
    { "<LocalLeader>n", vim.lsp.buf.rename, desc = "USER: LSP rename" }
    { "<LocalLeader>D", vim.lsp.buf.declaration, desc = "USER: LSP Goto Declaration" }
    { "<LocalLeader>d", vim.lsp.buf.definition, desc = "USER: LSP Goto Definition" }
    { "<LocalLeader>r", vim.lsp.buf.references, desc = "USER: LSP Goto Reference" }
    { "<LocalLeader>i", vim.lsp.buf.implementation, desc = "USER: LSP Goto Implementation" }
    { "<LocalLeader>t", vim.lsp.buf.type_definition, desc = "USER: LSP Goto TypeDefinition" }
    { "<LocalLeader>a", vim.lsp.buf.code_action, desc = "USER: LSP Code Action", mode = { "n", "x" } }
    { "<LocalLeader>o", vim.lsp.buf.document_symbol, desc = "USER: LSP Symbols" }
    { "<LocalLeader>O", vim.lsp.buf.workspace_symbol, desc = "USER: LSP Symbols" }
