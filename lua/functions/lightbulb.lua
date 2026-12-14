vim.fn.sign_define ("CodeAction", { text = Icon.Misc.lightbulb, texthl = "CodeActionSign" })
hlDyn "CodeActionSign" "DiagnosticHint"

local placed     = {}
local generation = 0
local function clear(bufnr)
        if vim.api.nvim_buf_is_valid (bufnr) then
                vim.fn.sign_unplace ("CodeAction", { buffer = bufnr })
        end
        placed[bufnr] = nil
end

local function update(bufnr, lnum)
        if not vim.api.nvim_buf_is_valid (bufnr) then return end
        if bufnr ~= vim.api.nvim_get_current_buf () then return end
        local line               = vim.api.nvim_buf_get_lines (bufnr, lnum - 1, lnum, false)[1] or ""
        local params             = {
                textDocument = vim.lsp.util.make_text_document_params (),
                context      = { diagnostics = vim.lsp.diagnostic.from (vim.diagnostic.get (bufnr, { lnum = lnum - 1 })) },
                range        = {
                        start   = { line = lnum - 1, character = 0 },
                        ["end"] = { line = lnum - 1, character = #line },
                },
        }
        generation               = generation + 1
        local current_generation = generation
        local clients            = vim.lsp.get_clients { bufnr = bufnr }
        local supported          = false
        for _, client in ipairs (clients) do
                if client:supports_method "textDocument/codeAction" then
                        supported = true
                        vim.lsp.buf_request_all (bufnr, "textDocument/codeAction", params, function(responses)
                                vim.schedule (function()
                                        if current_generation ~= generation then return end
                                        if not vim.api.nvim_buf_is_valid (bufnr) then return end
                                        if bufnr ~= vim.api.nvim_get_current_buf () then return end
                                        if vim.api.nvim_win_get_cursor (0)[1] ~= lnum then return end
                                        local found = false
                                        for _, response in pairs (responses) do
                                                if response.result and #response.result > 0 then
                                                        found = true
                                                        break
                                                end
                                        end
                                        if found and not placed[bufnr] then
                                                vim.fn.sign_place (0, "CodeAction", "CodeAction", bufnr,
                                                                   { lnum = lnum, priority = 4000 })
                                                placed[bufnr] = true
                                        elseif not found and placed[bufnr] then
                                                clear (bufnr)
                                        end
                                end)
                        end)
                end
        end
        if not supported then clear (bufnr) end
end

local timer = vim.uv.new_timer () ---@cast timer uv.uv_timer_t
local function debounce(bufnr, lnum)
        timer:stop ()
        timer:start (20, 0, vim.schedule_wrap (T (update) (bufnr, lnum)))
end

---- AUTOCMDS ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
auq "BufLeave" { callback = function(ctx)
        generation = generation + 1
        clear (ctx.buf)
end }
auq "DiagnosticChanged" { callback = function(ctx)
        if ctx.buf ~= vim.api.nvim_get_current_buf () then return end
        debounce (ctx.buf, vim.api.nvim_win_get_cursor (0)[1])
end }
auq "CursorHold" { callback = function(ctx) debounce (ctx.buf, vim.api.nvim_win_get_cursor (0)[1]) end }
