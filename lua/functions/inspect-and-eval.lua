local T = require "utils.luq".applicator.thunk

local o      = vim.o
local bo     = vim.bo
local fn     = vim.fn
local hl     = vim.hl
local ts     = vim.treesitter
local uv     = vim.uv
local ui     = vim.ui
local wo     = vim.wo
local api    = vim.api
local cmd    = vim.cmd
local lsp    = vim.lsp
local levels = vim.log.levels
--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

local function bufferInfo()
        local pseudo_tilde  = "∼"
        local clients       = lsp.get_clients { bufnr = 0 }
        local longest_name  = vim
            .iter (clients)
            :fold (0, function(acc, client) return math.max (acc, #client.name) end) ---@param client vim.lsp.ClientConfig
        local lsps          = vim.tbl_map (function(client)
                                                   local pad  = (" "):rep (math.min (longest_name - #client.name)).." "
                                                   local root = client.root_dir
                                                       and client.root_dir:gsub ("/Users/%w+", pseudo_tilde)
                                                       or "*Single file mode*"
                                                   return ("[%s]%s%s"):format (client.name, pad, root)
                                           end, clients)
        local indent_type   = bo.expandtab and "spaces" or "tabs"
        local indent_amount = bo.expandtab and bo.tabstop or bo.shiftwidth
        local level         = levels.DEBUG
        local opts          = { title = "Inspect buffer", timeout = 10000 }
        local out           = extl {
                "[bufnr]     "..api.nvim_get_current_buf (),
                "[winid]     "..api.nvim_get_current_win (),
                "[filetype]  "..(bo.filetype == "" and '""' or bo.filetype),
                "[buftype]   "..(bo.buftype == "" and '""' or bo.buftype),
                "[foldlevel] "..(wo.foldlevel == "" and '""' or wo.foldlevel),
                ("[indent]    %s (%s)"):format (indent_type, indent_amount),
                "[cwd]       "..(uv.cwd () or "nil"):gsub ("/Users/%w+", pseudo_tilde),
                "",
        } (guard {
                { #lsps > 0, { "Attached LSPs with root", unpack (lsps) } },
                "No LSPs attached" })
        vim.notify (table.concat (out, "\n"), level, opts)
end

local function nodeAtCursor()
        local config   = { hlDuration = 1500, hlGroup = "Search", maxChildren = 4 }
        local ok, node = pcall (ts.get_node)
        if not (ok and node) then return vim.notify ("No node under cursor", levels.DEBUG) end
        local parent = node:parent () and node:parent ():type () or "."
        local tree   = { parent, "└── "..node:type () }
        for childIdx = 1, config.maxChildren do
                local child = node:child (childIdx)
                if not child then break end
                table.insert (tree, ("      ├── %s"):format (child:type ()))
        end
        tree[#tree] = tree[#tree]:gsub ("├", "└")
        local msg   = table.concat (tree, "\n")
        vim.notify (msg, levels.DEBUG, { title = "Node at cursor" })
        local start_row, start_col = node:start ()
        local end_row, end_col     = node:end_ ()
        local ns                   = api.nvim_create_namespace "node-highlight"
        case (start_row) {
                end_row = T (hl.range) (0, ns, config.hlGroup, { start_row, start_col }, { start_row, end_col }),
                _       = function()
                        hl.range (0, ns, config.hlGroup, { start_row, start_col }, { start_row, -1 })
                        local lnum = start_row + 1
                        while lnum < end_row do
                                hl.range (0, ns, config.hlGroup, { lnum, 0 }, { lnum, -1 })
                                lnum = lnum + 1
                        end
                        hl.range (0, ns, config.hlGroup, { end_row, 0 }, { end_row, end_col })
                end }
        vim.defer_fn (T (api.nvim_buf_clear_namespace) (0, ns, 0, -1),                                        config.hlDuration)
        vim.defer_fn (T (api.nvim_buf_clear_namespace) (0, api.nvim_create_namespace "searchCounter", 0, -1), 1)
end

local function lspCapabilities()
        local clients = lsp.get_clients { bufnr = 0 }
        if #clients == 0 then return vim.notify ("No LSPs attached", levels.WARN) end
        ui.select (clients, {
                           prompt      = "Select LSP:",
                           kind        = "plain",
                           format_item = function(client) return client.name end,
                   }, function(client)
                           if not client then return end
                           local level = levels.DEBUG
                           local opts  = { title = client.name.." capabilities", ft = "lua" }
                           local text  = "-- for a full view, open in notification history\n"..vim.inspect {
                                   capabilities        = client.capabilities,
                                   server_capabilities = client.server_capabilities,
                                   config              = client.config }
                           vim.notify (text, level, opts)
                   end)
end

local function evalNvimLua()
        local function eval(input)
                if not input or input == "" then return end
                local level = levels.DEBUG
                local opts  = { title = "Eval", ft = "lua" }
                local out   = fn.luaeval (input)
                vim.notify (vim.inspect (out), level, opts)
        end
        local cfg = {
                { prompt = "eval:", win = { ft = "lua" } },
                { prompt = "eval:", win = { ft = "lua", border = Border.Default.None, width = o.columns, col = o.columns, row = o.lines } } }
        case (fn.mode ()) {
                n = T (ui.input) (cfg[1], eval),
                _ = function()
                        cmd.normal { '"zy', bang = true }
                        eval (fn.getreg "z")
                end }
end

local function runFile()
        cmd "silent update"
        local ft          = bo.filetype
        local filepath    = api.nvim_buf_get_name (0)
        local has_shebang = api.nvim_buf_get_lines (0, 0, 1, false)[1]:find "^#!"
        if filepath:find "nvim" then return case (ft) { [{ "lua", "sh" }] = cmd "source" } end
        if not has_shebang then return vim.notify ("File has no shebang", levels.WARN) end
        cmd "! chmod +x %"
        return ft == "sh" and cmd "! ./%" or cmd "! %"
end

local function inspectNodeAncestors()
        local node = ts.get_node ()
        if not node then return vim.notify ("No node under cursor", levels.WARN) end
        local ancestors = {}
        while node do
                table.insert (ancestors, 1, node:type ())
                node = node:parent ()
        end
        local out = "↑ "..table.concat (ancestors, "\n| ")
        vim.notify (out, nil, { title = "Node ancestors" })
end

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
return {
        bufferInfo           = bufferInfo,
        nodeAtCursor         = nodeAtCursor,
        lspCapabilities      = lspCapabilities,
        evalNvimLua          = evalNvimLua,
        runFile              = runFile,
        inspectNodeAncestors = inspectNodeAncestors,
}
