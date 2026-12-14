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
        if vim.fn.hlexists (name) then
                local group = vim.api.nvim_get_hl (0, { name = name })
                local fg    = group.fg ---@cast fg number
                local bg    = group.bg ---@cast bg number
                return {
                        fg = fg == nil and "NONE" or parseHex (fg),
                        bg = bg == nil and "NONE" or parseHex (bg)
                }
        end
        return fallback or {}
end

---- BACKDROP ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
local function isFloatingWin()
        local win = vim.api.nvim_get_current_win ()
        return vim.api.nvim_win_get_config (win).relative ~= ""
end

---@param delEvents? vim.api.keyset.events|vim.api.keyset.events[]
---@param delPattern? (`string|array?`)
local function addBackdrop(delEvents, delPattern, backdropLevel)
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
                        if isFloatingWin () and vim.api.nvim_buf_is_valid (backdrop_bufnr) then
                                vim.api.nvim_buf_delete (backdrop_bufnr, { force = true })
                        end
                        if vim.api.nvim_win_is_valid (win) then
                                vim.api.nvim_win_close (win, true)
                        end
                end }
end

---- VISUAL --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
local function visReg()
        local reg   = vim.fn.getregionpos (vim.fn.getpos "v", vim.fn.getpos ".")
        local start = { reg[1][1][2], reg[1][1][3] }
        local stop  = { reg[1][2][2], reg[1][2][3] }
        return { start, stop }
end

local function visLines()
        local reg   = vim.fn.getregionpos (vim.fn.getpos "v", vim.fn.getpos ".")
        local start = { reg[1][1][2], reg[1][1][3] }
        local stop  = { reg[1][2][2], reg[1][2][3] }
        local lines = vim.api.nvim_buf_get_text (0, start[1] - 1, start[2] - 1, stop[1] - 1, stop[2] + 1, {})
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
