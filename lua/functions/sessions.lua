local M = {}
--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

local function path()
        return vim.fn.stdpath "data".."/sessions/"..vim.fn.getcwd ():gsub ("/", "%%")..".vim"
end

function M.save()
        vim.fn.mkdir (vim.fn.stdpath "data".."/sessions/", "p")
        if vim.bo[vim.api.nvim_get_current_buf ()].filetype == "snacks_dashboard" then return end
        vim.cmd ("mksession! "..vim.fn.fnameescape (path ()))
end

function M.restore()
        local file = path ()
        if vim.fn.filereadable (file) == 0 then return false end
        vim.cmd ("silent! source "..vim.fn.fnameescape (file))
        return true
end

auq "VimEnter" { nested = true, callback = function() if vim.fn.argc () == 0 then M.restore () end end }
auq "VimLeavePre" { callback = M.save }

cmq "SessionSave" (M.save) {}
cmq "SessionRestore" (M.restore) {}

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
return M
