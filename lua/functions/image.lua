local T = require "utils.luq".Applicators.thunk

local fn  = vim.fn
local api = vim.api
local img = vim.ui.img
local net = vim.net

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

local function parseImage(line)
        local l        = vim.trim (line)
        local is_image = l:sub (1, 2) == "!["
        if not is_image then return nil end
        local image = vim.split (l, "%(")[2]
        image       = image:sub (1, #image - 1)
        return image
end

local function isWeb(file)
        return file:sub (1, 4) == "http"
end

local function getBlob(file, callback)
        if not isWeb (file) then
                return callback (fn.readblob (file))
        end
        net.request (file, {}, function(_, res)
                if res then vim.schedule (T (callback) (res.body)) end
        end)
end

local function getCursor(win)
        local cur = api.nvim_win_get_cursor (win)
        local pos = api.nvim_win_get_position (win)
        local row = pos[1] + cur[1]
        local col = pos[2] + fn.virtcol "." - 1
        return row, col
end

local function getImageDimensions(file)
        local result = fn.systemlist { "identify", "-format", "%w %h", file }
        if vim.v.shell_error ~= 0 then return nil end
        local width, height = result[1]:match "(%d+)%s+(%d+)"
        return tonumber (width), tonumber (height)
end

local function fitImage(width, height, maxWidth, maxHeight)
        local scale = math.min (maxWidth / width, maxHeight / height)
        return math.floor (width * scale),
            math.floor (height * scale)
end

local function show(content, file, win)
        if not api.nvim_win_is_valid (win) then return end
        local row, col      = getCursor (win)
        local width, height = getImageDimensions (file)
        if not width then return end
        width, height = fitImage (width, height, 55, 55)
        img.del (math.huge)
        img.set (content, {
                col    = col + 2,
                row    = row,
                width  = width,
                height = height,
        })
end

auq { "CursorMoved", "CursorHold" } {
        callback = function()
                local win = api.nvim_get_current_win ()
                if not api.nvim_win_is_valid (win) then return end
                local line = api.nvim_get_current_line ()
                local file = parseImage (line)
                if file == nil then return end
                if not isWeb (file) and fn.filereadable (file) ~= 1 then return end
                getBlob (file, function(content) show (content, file, win) end)
        end }
