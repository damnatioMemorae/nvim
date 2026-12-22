local M = {}
--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

function M.bufferInfo()
        local pseudo_tilde  = "∼"
        local clients       = vim.lsp.get_clients { bufnr = 0 }
        local longest_name  = vim.iter (clients)
            :fold (0, function(acc, client) return math.max (acc, #client.name) end) ---@param client vim.lsp.ClientConfig
        local lsps          = vim.tbl_map (function(client)
                                                   local pad  = (" "):rep (math.min (longest_name - #client.name)).." "
                                                   local root = client.root_dir
                                                       and client.root_dir:gsub ("/Users/%w+", pseudo_tilde)
                                                       or "*Single file mode*"
                                                   return ("[%s]%s%s"):format (client.name, pad, root)
                                           end, clients)
        local indent_type   = vim.bo.expandtab and "spaces" or "tabs"
        local indent_amount = vim.bo.expandtab and vim.bo.tabstop or vim.bo.shiftwidth
        local level         = vim.log.levels.DEBUG
        local opts          = { title = "Inspect buffer", timeout = 10000 }
        local out           = extl {
                "[bufnr]     "..vim.api.nvim_get_current_buf (),
                "[winid]     "..vim.api.nvim_get_current_win (),
                "[filetype]  "..(vim.bo.filetype == "" and '""' or vim.bo.filetype),
                "[buftype]   "..(vim.bo.buftype == "" and '""' or vim.bo.buftype),
                "[foldlevel] "..(vim.wo.foldlevel == "" and '""' or vim.wo.foldlevel),
                ("[indent]    %s (%s)"):format (indent_type, indent_amount),
                "[cwd]       "..(vim.uv.cwd () or "nil"):gsub ("/Users/%w+", pseudo_tilde),
                "",
        } (guard {
                { #lsps > 0, { "Attached LSPs with root", unpack (lsps) } },
                "No LSPs attached" })
        vim.notify (table.concat (out, "\n"), level, opts)
end

function M.nodeAtCursor()
        local config   = { hlDuration = 1500, hlGroup = "Search", maxChildren = 6 }
        local ok, node = pcall (vim.treesitter.get_node)
        if not (ok and node) then return vim.notify ("No node under cursor", vim.log.levels.DEBUG) end
        local parent = node:parent () and node:parent ():type () or "."
        local tree   = { parent, "└── "..node:type () }
        for childIdx = 1, config.maxChildren do
                local child = node:child (childIdx)
                if not child then break end
                table.insert (tree, ("      ├── %s"):format (child:type ()))
        end
        tree[#tree] = tree[#tree]:gsub ("├", "└")
        local msg   = table.concat (tree, "\n")
        vim.notify (msg, vim.log.levels.DEBUG, { title = "Node at cursor" })
        local start_row, start_col = node:start ()
        local end_row, end_col     = node:end_ ()
        local ns                   = vim.api.nvim_create_namespace "node-highlight"
        case (start_row) {
                end_row = T (vim.hl.range) (0, ns, config.hlGroup, { start_row, start_col }, { start_row, end_col }),
                _       = function()
                        vim.hl.range (0, ns, config.hlGroup, { start_row, start_col }, { start_row, -1 })
                        local lnum = start_row + 1
                        while lnum < end_row do
                                vim.hl.range (0, ns, config.hlGroup, { lnum, 0 }, { lnum, -1 })
                                lnum = lnum + 1
                        end
                        vim.hl.range (0, ns, config.hlGroup, { end_row, 0 }, { end_row, end_col })
                end }
        vim.defer_fn (T (vim.api.nvim_buf_clear_namespace) (0, ns, 0, -1),                                            config.hlDuration)
        vim.defer_fn (T (vim.api.nvim_buf_clear_namespace) (0, vim.api.nvim_create_namespace "searchCounter", 0, -1), 1)
end

function M.lspCapabilities()
        local clients = vim.lsp.get_clients { bufnr = 0 }
        if #clients == 0 then return vim.notify ("No LSPs attached", vim.log.levels.WARN) end
        return vim.ui.select (clients, {
                                      prompt      = "Select LSP:",
                                      kind        = "plain",
                                      format_item = function(client) return client.name end,
                              }, function(client)
                                      if not client then return end
                                      local level = vim.log.levels.DEBUG
                                      local opts  = { title = client.name.." capabilities", ft = "lua" }
                                      local text  = "-- for a full view, open in notification history\n"..vim.inspect {
                                              capabilities        = client.capabilities,
                                              server_capabilities = client.server_capabilities,
                                              config              = client.config }
                                      vim.notify (text, level, opts)
                              end)
end

function M.evalNvimLua()
        local function eval(input)
                if not input or input == "" then return end
                local level = vim.log.levels.DEBUG
                local opts  = { title = "Eval", ft = "lua" }
                local out   = vim.fn.luaeval (input)
                return vim.notify (vim.inspect (out), level, opts)
        end
        local cfg = {
                { ft = "lua" },
                { ft = "lua", border = Border.Default.None, width = vim.o.columns, col = vim.o.columns, row = vim.o.lines } }
        return case (vim.fn.mode ()) {
                n = T (vim.ui.input) ({ prompt = "eval:", prompt_pos = "left", win = head (cfg) }, eval),
                _ = function()
                        vim.cmd.normal { '"zy', bang = true }
                        eval (vim.fn.getreg "z")
                end }
end

function M.runFile()
        vim.cmd "silent update"
        local ft          = vim.bo.filetype
        local filepath    = vim.api.nvim_buf_get_name (0)
        local has_shebang = vim.api.nvim_buf_get_lines (0, 0, 1, false)[1]:find "^#!"
        if filepath:find "nvim" then return case (ft) { [{ "lua", "sh" }] = vim.cmd "source" } end
        if not has_shebang then return vim.notify ("File has no shebang", vim.log.levels.WARN) end
        vim.cmd "! chmod +x %"
        return ft == "sh" and vim.cmd "! ./%" or vim.cmd "! %"
end

function M.inspectNodeAncestors()
        local node = vim.treesitter.get_node ()
        if not node then return vim.notify ("No node under cursor", vim.log.levels.WARN) end
        local ancestors = {}
        while node do
                table.insert (ancestors, 1, node:type ())
                node = node:parent ()
        end
        local out = "↑ "..table.concat (ancestors, "\n| ")
        vim.notify (out, nil, { title = "Node ancestors" })
end

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
return M
