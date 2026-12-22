local M = {}
--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

local function terminals()
        return vim.iter (vim.api.nvim_list_bufs ())
            :filter (function(buf)
                    return vim.bo[buf].buftype == "terminal"
                        and vim.fn.bufloaded (buf) == 1
            end)
            :totable ()
end
local function newTerminal(name)
        vim.cmd.terminal (vim.o.shell)
        vim.cmd ("file term://"..name)
        vim.api.nvim_set_option_value ("buflisted", false, { buf = 0 })
        vim.api.nvim_set_option_value ("modified",  true,  { buf = 0 })
end

local last_term = nil
local function openTerminal(kind)
        local buf = nil
        if last_term ~= nil and vim.fn.bufloaded (last_term) == 1 then
                buf = last_term
        else
                local terms = terminals ()
                if #terms > 0 then buf = terms[1] end
        end
        buf       = case (buf) {
                [X.nilq] = vim.api.nvim_create_buf (false, true),
                _        = id }
        local win = winq (buf) (case (kind) {
                hor  = {
                        width = math.floor (vim.o.columns * 0.26),
                        style = "minimal",
                        split = "right" },
                vert = {
                        height = math.floor (vim.o.lines * 0.30),
                        style  = "minimal",
                        split  = "below" },
                full = {
                        relative = "editor",
                        style    = "minimal",
                        width    = vim.o.columns,
                        height   = vim.o.lines - vim.o.cmdheight,
                        row      = 0,
                        col      = 0 } })
        case (vim.bo[buf].buftype) {
                terminal = T (vim.cmd) "startinsert",
                _        = T (newTerminal) "default" }
        vim.api.nvim_set_option_value ("winhighlight", "Normal:Normal", { win = win })
end

---- EXPORT --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
function M.new()
        local name = vim.fn.input "new-terminal: "
        if name ~= "" then newTerminal (name) end
end

function M.pick()
        local items = vim.iter (vim.fn.getbufinfo { bufloaded = 1 })
            :filter (function(_) ---@param _ vim.fn.getbufinfo.ret.item
                    return vim.bo[_.bufnr].buftype == "terminal" and _.bufnr ~= vim.api.nvim_get_current_buf ()
            end)
            :totable ()
        return case (#items) {
                [0] = T (vim.api.nvim_echo) ({ { "No other terminals found" } }, false, {}),
                [1] = function()
                        vim.api.nvim_win_set_buf (0, items[1].bufnr)
                        vim.cmd "startinsert"
                end,
                _   = T (vim.ui.select) (items, { prompt = "Terminals:", format_item = function(item)
                                                 return vim.fn.fnamemodify (item.name, ":t")
                                         end }, function(item)
                                                 if item ~= nil then vim.api.nvim_win_set_buf (0, item.bufnr) end
                                                 vim.cmd "startinsert"
                                         end) }
end

function M.goTo(n)
        local terms = terminals ()
        local cur   = vim.api.nvim_get_current_buf ()
        case (vim.iter (terms):enumerate ():find (function(_, buf) return buf == cur end)) {
                [X.nilq] = id,
                _        = function(i)
                        local next = (i + n - 1) % #terms + 1
                        vim.api.nvim_win_set_buf (0, terms[next])
                        vim.cmd "startinsert"
                end }
end

function M.toggle(term)
        if vim.bo.buftype ~= "terminal" then return openTerminal (term) end
        last_term = vim.api.nvim_get_current_buf ()
        vim.cmd "close"
end

function M.exit(command)
        local running_term = vim.iter (vim.api.nvim_list_bufs ())
            :filter (function(buf) return vim.bo[buf].buftype == "terminal" and vim.fn.bufloaded (buf) == 1 end)
            :find (function(buf)
                    local job = vim.b[buf].terminal_job_id
                    return job and vim.fn.jobwait ({ job }, 0)[1] == -1 and buf or nil
            end)
        if running_term then
                vim.api.nvim_echo ({ { vim.fn.bufname (running_term).." has running process", "ErrorMsg" } }, false, {})
                last_term = running_term
                return
        end
        foreach (vim.v.argv) (function(_)
                vim.cmd (case (_) {
                        ["--embed"] = "quit",
                        _           = command })
        end)
end

---- AUTOCMDS ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
local group = vim.api.nvim_create_augroup ("USER: terminal", { clear = true })
auq { "TermOpen", "TermEnter", "BufWinEnter", "WinEnter" } {
        desc    = "USER: prevent terminal mode",
        group   = group,
        pattern = "term://*",
        command = "startinsert" }
auq { "TermLeave", "TermClose" } {
        desc     = "USER: explicity close terminal",
        group    = group,
        callback = function()
                vim.cmd "stopinsert"
                bkmq { "q", function()
                        M.goTo (1)
                        vim.api.nvim_buf_delete (vim.api.nvim_get_current_buf (), {})
                end }
        end }
auq "TermOpen" { -- TERMINAL
        group    = group,
        callback = function()
                vim.o.statuscolumn       = ""
                vim.opt_local.wrap       = false
                vim.opt_local.buflisted  = false
                vim.opt_local.modifiable = true
        end }

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
return M
