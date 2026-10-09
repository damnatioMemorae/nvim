local o    = vim.o
local bo   = vim.bo
local fn   = vim.fn
local ui   = vim.ui
local api  = vim.api
local cmd  = vim.cmd
local iter = vim.iter

local T = require "utils.luq".applicators.thunk

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

local function terminals()
        local terms = {}
        for _, buf in ipairs(vim.api.nvim_list_bufs()) do
                if bo[buf].buftype == "terminal" and fn.bufloaded(buf) == 1 then
                        table.insert(terms, buf)
                end
        end
        return terms
end

local function newTerminal(name)
        cmd.terminal(o.shell)
        cmd("file term://" .. name)
        api.nvim_set_option_value("buflisted", false, { buf = 0 })
        api.nvim_set_option_value("modified",  true,  { buf = 0 })
end

local last_term = nil
local function openTerminal()
        local buf = nil
        if last_term ~= nil and fn.bufloaded(last_term) == 1 then
                buf = last_term
        else
                local terms = terminals()
                if #terms > 0 then buf = terms[1] end
        end
        if buf == nil then buf = api.nvim_create_buf(false, true) end
        local win = api.nvim_open_win(buf, true, {
                relative = "editor",
                width    = o.columns,
                height   = o.lines - o.cmdheight,
                row      = 0,
                col      = 0,
                style    = "minimal",

        })
        if bo[buf].buftype ~= "terminal" then
                newTerminal "default"
        else
                cmd "startinsert"
        end
        api.nvim_set_option_value("winhighlight", "Normal:Normal", { win = win })
end

local function goToTerm(n)
        return function()
                local terms = terminals()
                if #terms == 1 then return end
                local cur = api.nvim_get_current_buf()
                for i, buf in ipairs(terms) do
                        if buf == cur then
                                i = i + n
                                if i == 0 then
                                        i = #terms
                                elseif i > #terms then
                                        i = 1
                                end
                                api.nvim_win_set_buf(0, terms[i])
                                cmd.startinsert()
                                return
                        end
                end
        end
end

auq "TermClose" {
        desc     = "explicity close terminal",
        nested   = true,
        callback = function(ctx)
                cmd.stopinsert()
                bkmq { "q", function()
                        local buf = api.nvim_get_current_buf()
                        goToTerm(1)()
                        api.nvim_buf_delete(buf, {})
                end }
                auq "TermEnter" {
                        desc     = "prevent terminal mode",
                        callback = function() cmd.stopinsert() end,
                        buffer   = ctx.buf,
                }
        end,
}

kmq
{ "<M-Esc>", "<c-\\><c-n>", desc = "return to normal mode", mode = "t" }
    { "<M-T>", goToTerm(-1), desc = "Terminal prev", mode = "t" }
    { "<M-t>", goToTerm(1), desc = "Terminal next", mode = "t" }
    { "<M-n>", function()
            local name = fn.input "name: "
            if name ~= "" then newTerminal(name) end
    end, desc = "Terminal new", mode = "t" }
    { "<M-CR>", function()
            if bo.buftype ~= "terminal" then return openTerminal() end
            last_term = api.nvim_get_current_buf()
            cmd "close"
    end, desc = "Terminal toggle", mode = { "n", "t" } }
    { "<M-o>", function()
            local items = iter(fn.getbufinfo { bufloaded = 1 })
                :filter(function(bufinfo)
                        return bo[bufinfo.bufnr].buftype == "terminal"
                            and bufinfo.bufnr ~= api.nvim_get_current_buf()
                end)
                :totable()
            case(#items) {
                    [0] = T(api.nvim_echo)({ { "No other terminals found" } }, false, {}),
                    [1] = function()
                            api.nvim_win_set_buf(0, items[1].bufnr)
                            cmd.startinsert()
                    end,
                    _   = T(ui.select)(items, { prompt = "Terminals", format_item = function(item)
                                               return fn.fnamemodify(item.name, ":t")
                                       end }, function(item)
                                               if item ~= nil then api.nvim_win_set_buf(0, item.bufnr) end
                                               cmd.startinsert()
                                       end),
            }
    end, desc = "pick terminal", mode = "t" }
    { "<C-i>", function()
            for _, buf in ipairs(api.nvim_list_bufs()) do
                    if bo[buf].buftype == "terminal" and fn.bufloaded(buf) == 1 then
                            local pid    = vim.b[buf].terminal_job_pid
                            local handle = io.popen("pgrep -P " .. pid)
                            if handle == nil then return end
                            local child_pids_string = handle:read "*a"
                            handle:close()
                            if #child_pids_string > 0 then
                                    api.nvim_echo(
                                            { { fn.bufname(buf) .. " has running process", "ErrorMsg" } },
                                            false, {})
                                    last_term = buf
                                    return
                            end
                    end
            end
            iter(vim.v.argv):each(function(arg)
                    cmd(case(arg) {
                            ["--embed"] = "quit",
                            _           = "detach",
                    })
            end)
    end, desc = "safe exit" }
