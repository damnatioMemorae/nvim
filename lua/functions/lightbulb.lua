local T = require "utils.luq".Applicators.thunk

local fn   = vim.fn
local uv   = vim.uv
local api  = vim.api
local lsp  = vim.lsp
local diag = vim.diagnostic

local icon = Icon.Misc.lightbulb

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

fn.sign_define ("CodeAction", {
        text   = icon,
        texthl = "CodeActionSign",
})

hlDyn "CodeActionSign" "DiagnosticHint"

local function clear(bufnr)
        if api.nvim_buf_is_valid (bufnr) then
                fn.sign_unplace ("CodeAction", { buffer = bufnr })
        end
end

local function update(bufnr, lnum)
        if not api.nvim_buf_is_valid (bufnr) then return end
        clear (bufnr)
        local line    = api.nvim_buf_get_lines (bufnr, lnum - 1, lnum, false)[1] or ""
        local params  = {
                textDocument = lsp.util.make_text_document_params (),
                context      = { diagnostics = lsp.diagnostic.from (diag.get (bufnr, { lnum = lnum - 1 })) },
                range        = {
                        start   = { line = lnum - 1, character = 0 },
                        ["end"] = { line = lnum - 1, character = #line },
                },
        }
        local clients = vim.lsp.get_clients { bufnr = 0 }
        for _, client in ipairs (clients) do
                if client:supports_method "textDocument/codeAction" then
                        lsp.buf_request_all (bufnr, "textDocument/codeAction", params, function(responses)
                                vim.schedule (function()
                                        if not api.nvim_buf_is_valid (bufnr) then return end
                                        if bufnr ~= api.nvim_get_current_buf () then return end
                                        local current_lnum = api.nvim_win_get_cursor (0)[1]
                                        if current_lnum ~= lnum then return end
                                        for _, response in pairs (responses) do
                                                if response.result and #response.result > 0 then
                                                        fn.sign_place (0, "CodeAction", "CodeAction", bufnr,
                                                                       { lnum = lnum, priority = 4000 })
                                                        return
                                                end
                                        end
                                end)
                        end)
                end
        end
end

local timer = uv.new_timer ()
local function debounce(bufnr, lnum)
        ---@cast timer uv.uv_timer_t
        timer:stop ()
        timer:start (50, 0, T (vim.schedule) (T (update) (bufnr, lnum)))
end

auq "CursorMoved" { callback = function(ctx) debounce (ctx.buf, api.nvim_win_get_cursor (0)[1]) end }
auq "DiagnosticChanged" { callback = function(ctx)
        if ctx.buf ~= api.nvim_get_current_buf () then return end
        debounce (ctx.buf, api.nvim_win_get_cursor (0)[1])
end }
auq "BufLeave" { callback = function(ctx) clear (ctx.buf) end }
