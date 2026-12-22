local M = {}
---- HIGHLIGHTING --------------------------------------------------------------------------------------------------------------------------------------------------------------------------
---@param intColor number
---@return string
function M.parseHex(intColor)
        return string.format ("#%x", intColor)
end

---@param name string
---@param fallback? table
---@return table
function M.getHl(name, fallback)
        if vim.fn.hlexists (name) then
                local group = vim.api.nvim_get_hl (0, { name = name })
                local fg    = group.fg ---@cast fg number
                local bg    = group.bg ---@cast bg number
                return {
                        fg = fg == nil and "NONE" or M.parseHex (fg),
                        bg = bg == nil and "NONE" or M.parseHex (bg),
                }
        end
        return fallback or {}
end

---- TREESITTER ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------
function M.isNode(_)
        return function(node)
                return node:type () == _
        end
end

---- BACKDROP ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
function M.isFloatingWin()
        local win = vim.api.nvim_get_current_win ()
        return vim.api.nvim_win_get_config (win).relative ~= ""
end

---@param delEvents? vim.api.keyset.events|vim.api.keyset.events[]
---@param delPattern? (`string|array?`)
function M.addBackdrop(delEvents, delPattern, backdropLevel)
        delEvents            = delEvents or "WinClosed"
        delPattern           = delPattern or nil
        backdropLevel        = backdropLevel or vim.g.backdrop
        local backdrop_name  = "Backdrop"
        local zindex         = vim.api.nvim_win_get_config (vim.api.nvim_get_current_win ()).zindex
        local backdrop_bufnr = vim.api.nvim_create_buf (false, true)
        local win            = vim.api.nvim_open_win (backdrop_bufnr, false, {
                relative  = "editor",
                row       = 0,
                col       = 0,
                width     = vim.o.columns,
                height    = vim.o.lines,
                focusable = false,
                style     = "minimal",
                zindex    = zindex - 10,
        })
        vim.api.nvim_set_hl (0, backdrop_name, { bg = "#000000" })
        vim.wo[win].winhighlight        = "Normal:"..backdrop_name
        vim.wo[win].winblend            = backdropLevel
        vim.bo[backdrop_bufnr].buftype  = "nofile"
        vim.bo[backdrop_bufnr].filetype = "backdrop"
        vim.cmd "redraw"
        auq (delEvents) {
                pattern  = delPattern,
                callback = function()
                        if M.isFloatingWin () and vim.api.nvim_buf_is_valid (backdrop_bufnr) then
                                vim.api.nvim_buf_delete (backdrop_bufnr, { force = true })
                        end
                        if vim.api.nvim_win_is_valid (win) then
                                vim.api.nvim_win_close (win, true)
                        end
                end }
end

---- VISUAL --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
function M.visReg()
        local reg   = vim.fn.getregionpos (vim.fn.getpos "v", vim.fn.getpos ".")
        local start = { reg[1][1][2], reg[1][1][3] }
        local stop  = { reg[1][2][2], reg[1][2][3] }
        return { start, stop }
end

function M.visLines()
        local reg   = vim.fn.getregionpos (vim.fn.getpos "v", vim.fn.getpos ".")
        local start = { reg[1][1][2], reg[1][1][3] }
        local stop  = { reg[1][2][2], reg[1][2][3] }
        local lines = vim.api.nvim_buf_get_text (0, start[1] - 1, start[2] - 1, stop[1] - 1, stop[2] + 1, {})
        return lines
end

---- FILE IO -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
function M.readFile(filename)
        local content
        local f = io.open (filename, "r")
        if f then
                content = f:read "*a"
                f:close ()
        end
        return content
end

function M.readFileAsync(filename)
        local file_fd = vim.uv.fs_open (filename, "r", 438)
        if not file_fd then return nil end
        local stat = vim.uv.fs_fstat (file_fd)
        if not stat then return nil end
        local data = vim.uv.fs_read (file_fd, stat.size, 0)
        vim.uv.fs_close (file_fd)
        return data
end

---- STRING --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
function M.surWith(sur)
        return function(str) return sur..str..sur end
end

function M.toStrTbl(_)
        return { tostring (_) }
end

---- LINES ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
local Lines = {}

function Lines.build(header)
        local function normalize(_)
                return case (_) {
                        [X.lenq (1)] = { _ },
                        [X.tblq]     = id,
                        [X.strq]     = Lines.split }
        end
        return function(footer)
                return function(content)
                        local res = {}
                        vim.list_extend (res, normalize (header))
                        vim.list_extend (res, normalize (content))
                        vim.list_extend (res, normalize (footer))
                        return res
                end
        end
end

function Lines.split(_)
        local lines = vim.split (_, "\n", { plain = true })
        if #lines ~= 1 and last (init (lines)) == "" then table.remove (lines, #lines - 1) end
        return lines
end

function Lines.uSplit(_)
        local lines = vim.split (_, "\n", { plain = true })
        if #lines ~= 1 and last (init (lines)) == "" then table.remove (lines, #lines - 1) end
        return unpack (lines)
end

function Lines.insert(opts)
        return function(block)
                local region = type (block) == "table" and block or double (block)
                return function(text)
                        local lines = case (text) {
                                [X.tblq] = id,
                                [X.strq] = M.split,
                                _        = M.toStrTbl }
                        vim.api.nvim_buf_set_lines (last (opts),
                                                    head (region),
                                                    last (region),
                                                    false,
                                                    lines)
                        return head (opts) and vim.cmd "w"
                end
        end
end

M.Lines = Lines
--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
return M
