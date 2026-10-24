local b    = vim.b
local o    = vim.o
local bo   = vim.bo
local fn   = vim.fn
local ui   = vim.ui
local api  = vim.api
local cmd  = vim.cmd
local iter = vim.iter

local q = require "utils.luq".Matching.Patterns
local T = require "utils.luq".Applicators.thunk

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

local function terminals()
        return iter (api.nvim_list_bufs ())
            :filter (function(buf)
                    return bo[buf].buftype == "terminal"
                        and fn.bufloaded (buf) == 1
            end)
            :totable ()
end

local function newTerminal(name)
        cmd.terminal (o.shell)
        cmd ("file term://"..name)
        api.nvim_set_option_value ("buflisted", false, { buf = 0 })
        api.nvim_set_option_value ("modified",  true,  { buf = 0 })
end

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

local last_term = nil
local function openTerminal(kind)
        local buf = nil
        if last_term ~= nil and fn.bufloaded (last_term) == 1 then
                buf = last_term
        else
                local terms = terminals ()
                if #terms > 0 then buf = terms[1] end
        end
        buf          = case (buf) {
                [q.nilq] = api.nvim_create_buf (false, true),
                _        = id }
        local config = case (kind) {
                hor  = {
                        width = math.floor (o.columns * 0.26),
                        split = "right",
                        style = "minimal",
                },
                vert = {
                        height = math.floor (o.lines * 0.30),
                        split  = "below",
                        style  = "minimal",
                },
                full = {
                        relative = "editor",
                        width    = o.columns,
                        height   = o.lines - o.cmdheight,
                        row      = 0,
                        col      = 0,
                        style    = "minimal",
                },
        }
        local win    = api.nvim_open_win (buf, true, config)
        case (bo[buf].buftype) {
                terminal = T (cmd) "startinsert",
                _        = T (newTerminal) "default" }
        api.nvim_set_option_value ("winhighlight", "Normal:Normal", { win = win })
end

local function goTo(n)
        return function()
                local terms = terminals ()
                local cur   = api.nvim_get_current_buf ()
                case (iter (terms):enumerate ():find (function(_, buf) return buf == cur end)) {
                        [q.nilq] = id,
                        _        = function(i)
                                local next = (i + n - 1) % #terms + 1
                                api.nvim_win_set_buf (0, terms[next])
                                cmd "startinsert"
                        end }
        end
end

local function toggle(term)
        return function()
                if bo.buftype ~= "terminal" then return openTerminal (term) end
                last_term = api.nvim_get_current_buf ()
                cmd "close"
        end
end

local function new()
        local name = fn.input "name: "
        if name ~= "" then newTerminal (name) end
end

local function pick()
        local items = iter (fn.getbufinfo { bufloaded = 1 })
            :filter (function(bufinfo)
                    return bo[bufinfo.bufnr].buftype == "terminal"
                        and bufinfo.bufnr ~= api.nvim_get_current_buf ()
            end)
            :totable ()
        case (#items) {
                [0] = T (api.nvim_echo) ({ { "No other terminals found" } }, false, {}),
                [1] = function()
                        api.nvim_win_set_buf (0, items[1].bufnr)
                        cmd.startinsert ()
                end,
                _   = T (ui.select) (items, { prompt = "Terminals", format_item = function(item)
                                             return fn.fnamemodify (item.name, ":t")
                                     end }, function(item)
                                             if item ~= nil then api.nvim_win_set_buf (0, item.bufnr) end
                                             cmd.startinsert ()
                                     end),
        }
end

local function exit(command)
        return function()
                local running_term = iter (api.nvim_list_bufs ())
                    :filter (function(buf) return bo[buf].buftype == "terminal" and fn.bufloaded (buf) == 1 end)
                    :find (function(buf)
                            local job = b[buf].terminal_job_id
                            return job and fn.jobwait ({ job }, 0)[1] == -1 and buf or nil
                    end)
                if running_term then
                        api.nvim_echo ({ { fn.bufname (running_term).." has running process", "ErrorMsg" } }, false, {})
                        last_term = running_term
                        return
                end
                iter (vim.v.argv):each (function(arg)
                        cmd (case (arg) {
                                ["--embed"] = "quit",
                                _           = command })
                end)
        end
end

---- AUTOCMDS ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

auq "TermClose" {
        desc     = "explicity close terminal",
        nested   = true,
        callback = function(ctx)
                cmd "stopinsert"
                bkmq { "q", function()
                        goTo (1) ()
                        api.nvim_buf_delete (api.nvim_get_current_buf (), {})
                end }
                auq "TermEnter" {
                        desc    = "prevent terminal mode",
                        command = "startinsert",
                        buffer  = ctx.buf,
                }
        end,
}

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
return {
        new    = new,
        exit   = exit,
        pick   = pick,
        goTo   = goTo,
        toggle = toggle,
}
