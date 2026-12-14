cmq "Scratch" (function() -- SCRATCH
        vim.cmd "rightb 30new"
        local buf  = vim.api.nvim_get_current_buf ()
        local opts = { filetype = "scratch", buftype = "nofile", bufhidden = "wipe", swapfile = false, modifiable = true }
        foreach (opts) (function(name, value) vim.api.nvim_set_option_value (name, value, { buf = buf }) end)
end) { desc = "Open a scratch buffer", nargs = 0 }

cmq "SudoWrite" (function() -- SUDO WRITE
        local tmp = vim.fn.tempname ()
        vim.cmd ("write! "..tmp)
        vim.cmd ("terminal sudo tee % < "..tmp.." > /dev/null")
        vim.cmd "e!"
end) { desc = "Write with sudo" }

cmq "LspCapabilities" (function(ctx) -- LSP CAPABILITIES
        local client  = vim.lsp.get_clients { name = ctx.args }[1]
        local new_buf = vim.api.nvim_create_buf (true, true)
        local info    = {
                config              = client.config,
                capabilities        = client.capabilities,
                server_capabilities = client.server_capabilities,
        }
        vim.api.nvim_buf_set_lines (new_buf, 0, -1, false, vim.split (vim.inspect (info), "\n"))
        vim.api.nvim_buf_set_name (new_buf, client.name.." capabilities")
        vim.bo[new_buf].filetype = "lua"
        vim.cmd.buffer (new_buf)
        keymapq { "n", "q", vim.cmd.bdelete, buffer = new_buf }
end) {
            desc     = "Get LSP capabilities",
            nargs    = 1,
            complete = function()
                    return map (vim.lsp.get_clients { bufnr = 0 }) (function(_) return _.name end)
            end,
    }

do -- SSH
        local function terminal(command, cwd)
                vim.cmd "botright 15split"
                vim.cmd "enew"
                local job = vim.fn.jobstart (command, { term = true, cwd = cwd })
                if job <= 0 then return vim.notify ("Could not start terminal", vim.log.levels.ERROR) end
                vim.bo.bufhidden      = "hide"
                vim.bo.buflisted      = false
                vim.wo.number         = false
                vim.wo.relativenumber = false
                vim.wo.signcolumn     = "no"
                vim.cmd.startinsert ()
        end
        local function hosts(lead)
                local path   = vim.fn.expand "~/.ssh/config"
                local result = {}
                if vim.fn.filereadable (path) == 1 then
                        for _, line in ipairs (vim.fn.readfile (path)) do
                                local value = line:match "^%s*[Hh][Oo][Ss][Tt]%s+(.+)"
                                if value then
                                        for host in value:gsub ("#.*$", ""):gmatch "%S+" do
                                                if not host:find "[*?!]" and vim.startswith (host, lead) then
                                                        result[#result + 1] = host
                                                end
                                        end
                                end
                        end
                end
                table.sort (result)
                return result
        end
        cmq "SSH" (function(opts)
                local function connect(value)
                        if value and value:match "%S" then
                                terminal (vim.list_extend ({ "ssh" }, vim.split (value, "%s+", { trimempty = true })))
                        end
                end
                case (opts.args) {
                        [""] = T (vim.ui.input) ({ prompt = "remote:" }, connect),
                        _    = connect }
        end) { nargs = "*", complete = hosts }
        cmq "Remote" (function(opts)
                local function open(value)
                        if value and value:match "%S" then
                                local url  = value:match "^oil%-ssh://" and value or "oil-ssh://"..value
                                local auth = url:sub (11)
                                if not auth:find ("/", 1, true) then url = url.."/" end
                                require "oil".open (url)
                        end
                end
                case (opts.args) {
                        [""] = T (vim.ui.input) ({ prompt = "remote:" }, open),
                        _    = open }
        end) { nargs = "?", complete = hosts }
        kmq { "<leader>ss", "<Cmd>SSH<CR>" } { "<leader>se", "<Cmd>Remote<CR>" }
end
