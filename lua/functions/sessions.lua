local bo  = vim.bo
local fn  = vim.fn
local api = vim.api
local cmd = vim.cmd
local dir = fn.stdpath "data".."/sessions/"

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

local function path()
        local cwd = fn.getcwd ()
        return dir..cwd:gsub ("/", "%%")..".vim"
end

local function save()
        fn.mkdir (dir, "p")
        if bo[api.nvim_get_current_buf ()].filetype == "snacks_dashboard" then return end
        cmd ("mksession! "..fn.fnameescape (path ()))
end

local function restore()
        local file = path ()
        if fn.filereadable (file) == 0 then return false end
        cmd ("silent! source "..fn.fnameescape (file))
        return true
end

auq "VimEnter" { nested = true, callback = function() if fn.argc () == 0 then restore () end end }
auq "VimLeavePre" { callback = save }

cmq "SessionSave" (save) {}
cmq "SessionRestore" (restore) {}

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
return { save = save, restore = restore }
