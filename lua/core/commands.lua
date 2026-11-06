local bo   = vim.bo
local fn   = vim.fn
local api  = vim.api
local cmd  = vim.cmd
local lsp  = vim.lsp
local iter = vim.iter

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

cmq "SudoWrite" (function() -- SUDO WRITE
        local tmp = fn.tempname ()
        cmd ("write! "..tmp)
        cmd ("terminal sudo tee % < "..tmp.." > /dev/null")
        cmd "e!"
end) { desc = "Write with sudo" }

cmq "Scratch" (function() -- SCRATCH
        cmd "rightb 30new"
        local buf = api.nvim_get_current_buf ()
        iter { filetype = "scratch", buftype = "nofile", bufhidden = "wipe", swapfile = false, modifiable = true }
            :each (function(name, value) api.nvim_set_option_value (name, value, { buf = buf }) end) ---@param name string
end) { desc = "Open a scratch buffer", nargs = 0 }

cmq "LspCapabilities" (function(ctx) -- LSP CAPABILITIES
        local client  = lsp.get_clients { name = ctx.args }[1]
        local new_buf = api.nvim_create_buf (true, true)
        local info    = {
                config              = client.config,
                capabilities        = client.capabilities,
                server_capabilities = client.server_capabilities,
        }
        api.nvim_buf_set_lines (new_buf, 0, -1, false, vim.split (vim.inspect (info), "\n"))
        api.nvim_buf_set_name (new_buf, client.name.." capabilities")
        bo[new_buf].filetype = "lua"
        cmd.buffer (new_buf)
        keymapq { "n", "q", cmd.bdelete, buffer = new_buf }
end) {
            desc     = "Get LSP capabilities",
            nargs    = 1,
            complete = function()
                    return iter (lsp.get_clients { bufnr = 0 })
                        :map (function(client) return client.name end) ---@param client vim.lsp.Client
                        :totable ()
            end,
    }
