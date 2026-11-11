local T = require "utils.luq".applicator.thunk

local bo     = vim.bo
local wo     = vim.wo
local fn     = vim.fn
local ui     = vim.ui
local api    = vim.api
local cmd    = vim.cmd
local lsp    = vim.lsp
local iter   = vim.iter
local levels = vim.log.levels

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

cmq "Scratch" (function() -- SCRATCH
        cmd "rightb 30new"
        local buf = api.nvim_get_current_buf ()
        iter { filetype = "scratch", buftype = "nofile", bufhidden = "wipe", swapfile = false, modifiable = true }
            :each (function(name, value) api.nvim_set_option_value (name, value, { buf = buf }) end) ---@param name string
end) { desc = "Open a scratch buffer", nargs = 0 }

cmq "SudoWrite" (function() -- SUDO WRITE
        local tmp = fn.tempname ()
        cmd ("write! "..tmp)
        cmd ("terminal sudo tee % < "..tmp.." > /dev/null")
        cmd "e!"
end) { desc = "Write with sudo" }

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

do -- SSH
        local function terminal(command, cwd)
                cmd "botright 15split"
                cmd "enew"
                local job = fn.jobstart (command, { term = true, cwd = cwd })
                if job <= 0 then
                        return vim.notify ("Could not start terminal", levels.ERROR)
                end
                bo.bufhidden      = "hide"
                bo.buflisted      = false
                wo.number         = false
                wo.relativenumber = false
                wo.signcolumn     = "no"
                cmd.startinsert ()
        end
        local function hosts(lead)
                local path   = fn.expand "~/.ssh/config"
                local result = {}
                if fn.filereadable (path) == 1 then
                        for _, line in ipairs (fn.readfile (path)) do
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
                        [""] = T (ui.input) ({ prompt = "Remote: " }, connect),
                        _    = connect }
        end) { nargs = "*", complete = hosts }
        cmq "Remote" (function(opts)
                local function open(value)
                        if value and value:match "%S" then
                                local url  = value:match "^oil%-ssh://" and value or "oil-ssh://"..value
                                local auth = url:sub (11)
                                if not auth:find ("/", 1, true) then
                                        url = url.."/"
                                end
                                require "oil".open (url)
                        end
                end
                case (opts.args) {
                        [""] = T (ui.input) ({ prompt = "Remote: " }, open),
                        _    = open }
        end) { nargs = "?", complete = hosts }
        kmq
        { "<leader>ss", "<Cmd>SSH<CR>" }
            { "<leader>se", "<Cmd>Remote<CR>" }
        -- { "<leader>tt", T (terminal) (vim.o.shell) }
end
