local ns         = vim.api.nvim_create_namespace "qflist-diagnostics"
local per_buffer = {}

auq "QuickFixCmdPre" {
        pattern  = "make",
        callback = function()
                for bufnr, _ in pairs (per_buffer) do
                        vim.diagnostic.reset (ns, bufnr)
                end
                require "table.clear" (per_buffer)
        end }
auq "QuickFixCmdPost" {
        pattern  = "make",
        callback = function()
                local qf = vim.fn.getqflist { all = true, open = false }
                if qf then
                        local dgs = vim.diagnostic.fromqflist (qf.items)
                        for _, dg in ipairs (dgs) do
                                local bufnr = dg.bufnr
                                if per_buffer[bufnr] == nil then
                                        per_buffer[bufnr] = {}
                                end
                                per_buffer[bufnr][#per_buffer[bufnr] + 1] = dg
                        end
                        for bufnr, dgl in pairs (per_buffer) do
                                vim.diagnostic.set (ns, bufnr, dgl)
                        end
                end
        end }
