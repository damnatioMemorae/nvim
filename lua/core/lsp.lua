local g       = vim.g
local v       = vim.v
local o       = vim.o
local bo      = vim.bo
local fn      = vim.fn
local fs      = vim.fs
local ts      = vim.treesitter
local uv      = vim.uv
local wo      = vim.wo
local api     = vim.api
local cmd     = vim.cmd
local lsp     = vim.lsp
local diag    = vim.diagnostic
local iter    = vim.iter
local levels  = vim.log.levels
local augroup = api.nvim_create_augroup

local nano = require "functions.nano-plugins"
local L    = require "utils.functional".matching.eval
local T    = require "utils.functional".matching.thunk

---- DIAGNOSTICS ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------

local hl       = "DiagnosticVirtualText"
local severity = diag.severity
local signs    = {
        text  = { [severity.ERROR] = "", [severity.WARN] = "", [severity.INFO] = "", [severity.HINT] = "" },
        numhl = {
                [severity.ERROR] = hl .. "Error",
                [severity.WARN]  = hl .. "Warn",
                [severity.INFO]  = hl .. "Info",
                [severity.HINT]  = hl .. "Hint",
        },
}

diag.config {
        signs            = signs,
        virtual_text     = { source = false, current_line = nil },
        update_in_insert = false,
        severity_sort    = true,
}

---- HANDLERS ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

local OriginalRenameHandler         = lsp.handlers["textDocument/rename"]
lsp.handlers["textDocument/rename"] = function(err, result, ctx, config)
        OriginalRenameHandler(err, result, ctx, config)
        if err or not result then return end
        local changed_files, change_count = {}, 0
        if result.changes then
                changed_files = iter(vim.tbl_keys(result.changes))
                    :map(function(uri) return "- " .. fs.basename(vim.uri_to_fname(uri)) end)
                    :totable()
                change_count  = iter(result.changes)
                    :fold(0, function(sum, _, ch) return sum + #(ch.edits or ch) end)
        elseif result.documentChanges then
                changed_files = iter(result.documentChanges)
                    :map(function(file)
                            local uri   = file.textDocument and file.textDocument.uri or file.newUri
                            local extra = file.kind == "rename" and " (renamed)" or ""
                            return "* " .. fs.basename(vim.uri_to_fname(uri)) .. extra
                    end)
                    :totable()
                change_count  = iter(result.documentChanges)
                    :fold(0, function(sum, ch) return sum + (ch.edits and #ch.edits or 1) end)
        end
        assert(change_count > 0, "Unknown form of changes reported by LSP.")
        local s   = change_count > 1 and "s" or ""
        local msg = ("[%d] change%s"):format(change_count, s)
        if #changed_files > 1 then
                local file_list = table.concat(changed_files, "\n")
                msg             = ("%s in [%d] files\n%s"):format(msg, #changed_files, file_list())
        end
        vim.notify(msg, levels.WARN, { title = "Renamed with LSP", icon = "󰑕" })
        if #changed_files > 1 then cmd "silent! wall" end
end

---- POPUP ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

local orig_hover       = lsp.buf.hover
local orig_signature   = lsp.buf.signature_help
local orig_open_float  = diag.open_float
local signature        = { ---@diagnostic disable-line: unused-local
        anchor_bias = "above",
        border      = Border.Default.Normal,
        title       = "",
        title_pos   = "left",
        relative    = "cursor",
        height      = 1,
        wrap        = true,
        max_height  = math.floor(o.lines * 0.7),
        max_width   = math.floor(o.columns * 0.6),
}
local hover            = {
        anchor_bias = "above",
        border      = Border.Default.Normal,
        title       = "",
        title_pos   = "left",
        relative    = "cursor",
        wrap        = true,
        max_height  = math.floor(o.lines * 0.7),
        max_width   = math.floor(o.columns * 0.6),
}
local float            = {
        anchor_bias   = "below",
        border        = Border.Default.Normal,
        title         = "",
        title_pos     = "left",
        scope         = "cursor",
        severity_sort = true,
        source        = true,
}
lsp.buf.hover          = T(orig_hover, hover)
lsp.buf.signature_help = T(orig_signature, hover)
diag.open_float        = T(orig_open_float, float)

---- FUNCITONS -----------------------------------------------------------------------------------------------------------------------------------------------------------------------------

local CursorHold      = auq "CursorHold"
local CursorMoved     = auq "CursorMoved"
local CompleteChanged = auq "CompleteChanged"
local CursorHoldMoved = auq { "CursorHold", "CursorMoved" }

local lsp_augroup            = L(augroup, "LSP", { clear = true })
local hint_augroup           = L(augroup, "LSP inlay hints", { clear = false })
local doc_augroup            = L(augroup, "LSP document highlight", { clear = true })
local col_augroup            = L(augroup, "LSP document color", { clear = true })
local comp_augroup           = L(augroup, "LSP completion", { clear = true })
local compdoc_augroup        = L(augroup, "LSP completion doc", { clear = true }) ---@diagnostic disable-line: unused-local
local detatch_augroup        = L(augroup, "LSP detatch", { clear = true }) ---@diagnostic disable-line: unused-local
local auto_hover_augroup     = L(augroup, "LSP auto hover", { clear = true }) ---@diagnostic disable-line: unused-local
local on_type_format_augroup = L(augroup, "LSP detatch", { clear = true })

---@param client vim.lsp.Client
---@param _group string
---@param bufnr integer
---@param debounce integer
local function compDoc(client, _group, bufnr, debounce) ---@diagnostic disable-line: unused-local
        local timer = uv.new_timer()
        if not timer then vim.notify("Cannot create timer", levels.ERROR) end
        CompleteChanged {
                desc     = "LSP completion documentation",
                buffer   = bufnr,
                group    = comp_augroup(),
                callback = function()
                        ---@cast timer uv.uv_timer_t
                        timer:stop()
                        local client_id = vim.tbl_get(v.completed_item, "user_data", "nvim", "lsp", "client_id")
                        if client_id ~= client.id then return end
                        local item = vim.tbl_get(v.completed_item, "user_data", "nvim", "lsp", "completion_item")
                        if not item then return end
                        local complete_info = fn.complete_info { "selected" }
                        if vim.tbl_isempty(complete_info) then return end
                        local aboba = function(err, result)
                                if err ~= nil then return end
                                local docs = vim.tbl_get(result, "documentation", "value")
                                if not docs then return end
                                local wininfo = api.nvim__complete_set(complete_info.selected, { info = docs })
                                if vim.tbl_isempty(wininfo) or not api.nvim_win_is_valid(wininfo.winid) then return end
                                local doc_win = wininfo.winid
                                local doc_buf = wininfo.bufnr
                                api.nvim_win_set_config(doc_win, {
                                        border = "single",
                                        height = 15,
                                        width  = 60,
                                })
                                wo[doc_win].wrap          = true
                                wo[doc_win].conceallevel  = 2
                                wo[doc_win].concealcursor = "niv"
                                wo[doc_win].winhighlight  = "Normal:PmenuDoc"
                                bo[doc_win].syntax        = "markdown"
                                ts.start(doc_buf, "markdown")
                        end
                        timer:start(debounce, 0, vim.schedule_wrap(function()
                                client:request(lsp.protocol.Methods.completionItem_resolve, item, aboba, bufnr)
                        end))
                end,
        }
end

---@alias LspHandler fun(client: vim.lsp.Client, buf: number)
---@type LspHandler
local function autoHover(client, buf)
        CursorHold {
                desc     = "User: Show LSP hover doc automatically",
                group    = auto_hover_augroup(),
                pattern  = "*",
                callback = function()
                        if not g.autoHover then return end
                        local has_hover_provider = false
                        if g.inlayHints and client:supports_method "textDocument/hover" then
                                has_hover_provider = true
                        end
                        if not has_hover_provider then return end
                        local params = lsp.util.make_position_params(0, "utf-32")
                        client:request("textDocument/hover", params, function(err, result, _, _)
                                               if err or not result or not result.contents then return end
                                               local lines = lsp.util.convert_input_to_markdown_lines(result.contents)
                                               if vim.tbl_isempty(lines) then return end
                                               lsp.util.open_floating_preview(lines, "markdown", {
                                                       anchor_bias = "above",
                                                       border      = Border.Default.Normal,
                                                       title       = "",
                                                       title_pos   = "left",
                                                       relative    = "cursor",
                                                       wrap        = true,
                                                       max_height  = math.floor(o.lines * 0.7),
                                                       max_width   = math.floor(o.columns * 0.6),
                                               })
                                       end, buf)
                end,
        }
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
        if client:supports_method "textDocument/completion" and not pcall(require, "blink.cmp") then
                o.autocomplete  = true
                o.completeopt   = "fuzzy,menuone,noinsert,noselect,popup"
                o.pummaxwidth   = 80
                o.complete      = "o,.,w,b,u,f,t,i,d"
                o.previewheight = 3
                lsp.completion.enable(true, client.id, buf, {
                        autotrigger = false,
                        convert     = function(item)
                                return {
                                        abbr         = Icon.Kinds[lsp.protocol.CompletionItemKind[item.kind or "Text"]],
                                        abbr_hlgroup = lsp_abbr_hl[lsp.protocol.CompletionItemKind[item.kind or "Text"]],
                                        kind         = item.label:gsub("%b()", "") or "",
                                        kind_hlgroup = lsp_kind_hl[lsp.protocol.CompletionItemKind[item.kind or "Text"]],
                                        menu         = "",
                                }
                        end,
                })
                -- compDoc(client, _compdoc_augroup(), buf, 0)
        end
end

---@type LspHandler
local function inlayHints(client, buf)
        if fn.has "nvim-0.10" == 1 and g.inlayHints and client:supports_method "textDocument/inlayHint" then
                CursorHoldMoved {
                        desc     = "User: LSP inlay hints",
                        group    = hint_augroup(),
                        buffer   = buf,
                        callback = function() lsp.inlay_hint.enable(false) end,
                }
        end
end

---@type LspHandler
local function documentColor(client, buf)
        if fn.has "nvim-0.12" == 1 and client:supports_method "textDocument/documentColor" then
                CursorHoldMoved {
                        desc     = "User: LSP document color",
                        group    = col_augroup(),
                        buffer   = buf,
                        -- callback = function() lsp.document_color.enable(true, nil, { style = "background" }) end,
                        callback = function() lsp.document_color.enable(false) end,
                }
        end
end

---@type LspHandler
local function documentHighlight(client, buf)
        if fn.mode() ~= "i" and fn.has "nvim-0.11" == 1 and client:supports_method("textDocument/documentHighlight", 0) then
                CursorMoved {
                        desc     = "User: LSP Highlight symbol under cursor",
                        group    = doc_augroup(),
                        buffer   = buf,
                        callback = function()
                                local timer = uv.new_timer() ---@cast timer uv.uv_timer_t
                                timer:start(400, 0, vim.schedule_wrap(function()
                                        local row, col  = unpack(api.nvim_win_get_cursor(0))
                                        local node      = ts.get_node { pos = { row - 1, col } }
                                        local in_string = false
                                        while node do
                                                if node:type() == "string" or node:type() == "string_content" then
                                                        in_string = true
                                                        break
                                                end
                                                node = node:parent()
                                        end
                                        lsp.buf.clear_references()
                                        if not in_string then lsp.buf.document_highlight() end
                                end))
                        end,
                }
        end
end

---@type LspHandler
local function onTypeFormat(client, buf) ---@diagnostic disable-line: unused-local
        if fn.has "nvim-0.11" == 1 and client:supports_method("textDocument/documentHighlight", 0) then
                CursorMoved {
                        desc     = "User: LSP format while typing",
                        group    = on_type_format_augroup(),
                        buffer   = buf,
                        callback = function() lsp.on_type_formatting.enable(true, { lient_id = client }) end,
                }
        end
end

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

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
        group    = lsp_augroup(),
        callback = function(ctx)
                local client = L(function() return assert(lsp.get_client_by_id(ctx.data.client_id)) end)
                iter(opts):each(function(func, enabled) if enabled then funcs[func](client(), ctx.buf) end end)
        end,
}

---- KEYMAPS -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

local jump = function(_) return function() diag.jump { count = _, float = false } end end
local line = function()
        diag.config { virtual_lines = { current_line = true }, virtual_text = false }
        CursorMoved {
                group    = augroup("line-diagnostics", { clear = true }),
                callback = function()
                        diag.config { virtual_lines = false, virtual_text = false }
                        return true
                end,
        }
end

kq
""
    { "<leader>k", line, desc = "Diagnostic Lines" }
    { "<leader>ok", Toggle.autoHover, desc = "Auto Hover Toggle" }
    { "J", lsp.buf.signature_help, desc = "Signature Help" }
    { "K", lsp.buf.hover, desc = "Hover Documentation", unique = false }
    { "<M-d>", jump(1), desc = "Diagnostic Next", mode = { "n", "x" } }
    { "<M-D>", jump(-1), desc = "Diagnostic Prev", mode = { "n", "x" } }
    { "<M-j>", nano.scrollLspOrOtherWin(5), desc = "Scroll other win", remap = true }
    { "<M-k>", nano.scrollLspOrOtherWin(-5), desc = "Scroll other win", remap = true }
    { "<leader>d", diag.setloclist, desc = "Diagnostic loclist" }
    { "<leader>D", diag.setqflist, desc = "Diagnostic quickfix" }
    { "<LocalLeader>f", "gF", desc = ("LSP Goto ") .. "File" }
    { "<LocalLeader>D", lsp.buf.declaration, desc = "LSP Goto Declaration", unique = false }
    { "<LocalLeader>d", lsp.buf.definition, desc = "LSP Goto Definition", unique = false }
    { "<LocalLeader>r", lsp.buf.references, desc = "LSP Goto Reference", unique = false }
    { "<LocalLeader>i", lsp.buf.implementation, desc = "LSP Goto Implementation", unique = false }
    { "<LocalLeader>t", lsp.buf.type_definition, desc = "LSP Goto TypeDefinition", unique = false }
    { "<LocalLeader>a", lsp.buf.code_action, desc = "LSP Code Action", mode = { "n", "x" } }
    { "<LocalLeader>o", lsp.buf.document_symbol, desc = "LSP Symbols" }
    { "<LocalLeader>O", lsp.buf.workspace_symbol, desc = "LSP Symbols" }
