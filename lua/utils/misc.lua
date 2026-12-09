local o   = vim.o
local g   = vim.g
local bo  = vim.bo
local wo  = vim.wo
local fn  = vim.fn
local api = vim.api

---- HIGHLIGHTING --------------------------------------------------------------------------------------------------------------------------------------------------------------------------
---@param intColor number
---@return string
local function parseHex(intColor)
        return string.format ("#%x", intColor)
end

---@param name string
---@param fallback? table
---@return table
local function getHl(name, fallback)
        if fn.hlexists (name) then
                local group = api.nvim_get_hl (0, { name = name })
                local fg    = group.fg ---@cast fg number
                local bg    = group.bg ---@cast bg number
                return {
                        fg = fg == nil and "NONE" or parseHex (fg),
                        bg = bg == nil and "NONE" or parseHex (bg),
                }
        end
        return fallback or {}
end

---- BACKDROP ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
local function isFloatingWin()
        local win = api.nvim_get_current_win ()
        return api.nvim_win_get_config (win).relative ~= ""
end

---@param delEvents? vim.api.keyset.events|vim.api.keyset.events[]
---@param delPattern? (`string|array?`)
local function addBackdrop(delEvents, delPattern, backdropLevel)
        delEvents            = delEvents or "WinClosed"
        delPattern           = delPattern or nil
        backdropLevel        = backdropLevel or g.backdrop
        local backdrop_name  = "Backdrop"
        local zindex         = api.nvim_win_get_config (api.nvim_get_current_win ()).zindex
        local backdrop_bufnr = api.nvim_create_buf (false, true)
        local win            = api.nvim_open_win (backdrop_bufnr, false, {
                relative  = "editor",
                row       = 0,
                col       = 0,
                width     = o.columns,
                height    = o.lines,
                focusable = false,
                style     = "minimal",
                zindex    = zindex - 10,
        })
        api.nvim_set_hl (0, backdrop_name, { bg = "#000000" })
        wo[win].winhighlight        = "Normal:"..backdrop_name
        wo[win].winblend            = backdropLevel
        bo[backdrop_bufnr].buftype  = "nofile"
        bo[backdrop_bufnr].filetype = "backdrop"
        vim.cmd "redraw"
        auq (delEvents) {
                pattern  = delPattern,
                callback = function()
                        if isFloatingWin () and api.nvim_buf_is_valid (backdrop_bufnr) then
                                api.nvim_buf_delete (backdrop_bufnr, { force = true })
                        end
                        if api.nvim_win_is_valid (win) then
                                api.nvim_win_close (win, true)
                        end
                end }
end

---- VISUAL --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
local function visReg()
        local reg   = fn.getregionpos (fn.getpos "v", fn.getpos ".")
        local start = { reg[1][1][2], reg[1][1][3] }
        local stop  = { reg[1][2][2], reg[1][2][3] }
        return { start, stop }
end

local function visLines()
        local reg   = fn.getregionpos (fn.getpos "v", fn.getpos ".")
        local start = { reg[1][1][2], reg[1][1][3] }
        local stop  = { reg[1][2][2], reg[1][2][3] }
        local lines = api.nvim_buf_get_text (0, start[1] - 1, start[2] - 1, stop[1] - 1, stop[2] + 1, {})
        return lines
end

---- FILE IO -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
local function readFile(filename)
        local content
        local f = io.open (filename, "r")
        if f then
                content = f:read "*a"
                f:close ()
        end
        return content
end

local function readFileAsync(filename)
        local file_fd = vim.uv.fs_open (filename, "r", 438)
        if not file_fd then return nil end
        local stat = vim.uv.fs_fstat (file_fd)
        if not stat then return nil end
        local data = vim.uv.fs_read (file_fd, stat.size, 0)
        vim.uv.fs_close (file_fd)
        return data
end

---- STRING --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
local function surWith(sur)
        return function(str) return sur..str..sur end
end

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
return {
        surWith       = surWith,
        readFile      = readFile,
        readFileAsync = readFileAsync,
        addBackdrop   = addBackdrop,
        parseHex      = parseHex,
        getHl         = getHl,
        visReg        = visReg,
        visLines      = visLines,
}
