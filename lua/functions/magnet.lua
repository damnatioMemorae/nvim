local M = {}
---- HELPERS -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
---@param path string
---@param oneOf string[]
---@return boolean
local function matchesOneOf(path, oneOf)
        return vim.iter (oneOf):any (function(_) return path:find (_, nil, true) ~= nil end) ---@param _ string|number
end

---@param msg string
---@param lvl? "info"|"trace"|"debug"|"warn"|"error"
local function notify(msg, lvl)
        if not lvl then lvl = "info" end
        vim.notify (msg, vim.log.levels[lvl:upper ()], { title = "Magnet" })
end

---@param path string
---@return string
function M.fmtPathForStatusbar(path)
        local current = vim.fs.basename (vim.api.nvim_buf_get_name (0))
        local name    = case (vim.fs.basename (path)) {
                [current] = function(_) return vim.fs.basename (vim.fs.dirname (path)).."/".._ end,
                _         = id,
        }
        local max     = 30
        return #name > max and vim.trim (name:sub (1, max)).."…" or name
end

---- GET FILES -----------------------------------------------------------------------------------------------------------------------------------------------------------------------------
---@return string?
local function getAltBuffer()
        local listed_bufs = vim.fn.getbufinfo { buflisted = 1 }
        if listed_bufs == 1 then return end
        table.sort (listed_bufs, function(a, _) return a.lastused > _.lastused end)
        local alt_buf = vim.iter (listed_bufs)
            :find (function(_) ---@param _ vim.fn.getbufinfo.ret.item
                    local valid       = vim.api.nvim_buf_is_valid (_.bufnr)
                    local non_special = vim.bo[_.bufnr].buftype == "" and _.name ~= ""
                    local not_current = vim.api.nvim_get_current_buf () ~= _.bufnr
                    return valid and non_special and not_current
            end)
        if not alt_buf then return end
        return alt_buf.name
end

---@return string?
local function getAltOldfile()
        map (vim.v.oldfiles) (function(_)
                local exists    = vim.uv.fs_stat (_) ~= nil
                local ignored   = matchesOneOf (_, { "/COMMIT_EDITMSG", vim.fn.stdpath "data" })
                local same_file = _ == vim.api.nvim_buf_get_name (0)
                return (exists and not ignored and not same_file) and _
        end)
end

---@return string?
---@return string?
local function getMostChangedFile()
        local git_root = vim.system { "git", "rev-parse", "--show-toplevel" }:wait ()
        if git_root.code ~= 0 or not git_root.stdout then return nil, "Not in git repo." end
        local git_root_path   = vim.trim (git_root.stdout)
        local git_ls_response = vim.system { "git", "ls-files", "--others", "--exclude-standard" }:wait ()
        local new_files       = git_ls_response ~= "" and vim.split (git_ls_response.stdout, "\n") or {}
        foreach (new_files) (function(_)
                vim.system { "git", "add", "--intent-to-add", "--", _ }:wait ()
        end)
        local git_response  = vim.system { "git", "-C", git_root_path, "diff", "--numstat" }:wait ()
        local changed_files = vim.split (git_response.stdout, "\n", { trimempty = true })
        if #changed_files == 0 then return nil, "No files with changes found." end
        local most_changed_file = vim.iter (changed_files)
            :fold ({}, function(_, __) ---@param __ string
                    local lines_added, lines_deleted, rel_path = __:match "(%d+)%s+(%d+)%s+(.+)"
                    local is_binary                            = not (lines_added and lines_deleted and rel_path)
                    if is_binary then return _ end
                    rel_path           = rel_path:gsub ("{.+ => (.+)}", "%1")
                    local abs_path     = vim.fs.joinpath (git_root_path, rel_path)
                    local ignored      = matchesOneOf (abs_path, { "/info.plist", "/prefs.plist", "nvim-pack-lock.json" })
                    local file_deleted = vim.uv.fs_stat (abs_path) == nil
                    if ignored or file_deleted then return _ end
                    local lines_changed = tonumber (lines_added) + tonumber (lines_deleted)
                    if lines_changed > (_.lines or 0) then
                            _.lines = lines_changed
                            _.path  = abs_path
                    end
                    return _
            end)
        return most_changed_file.path and most_changed_file.path, nil or nil,
            "No changed file that is not ignored, deleted, or binary." ---@diagnostic disable-line: redundant-return-value
end

---- GOTO ----------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
function M.gotoAltFile()
        if vim.bo.buftype ~= "" then return notify ("Cannot do that in special buffer.", "warn") end
        return case (getAltBuffer () or getAltOldfile ()) {
                [X._nilq] = function(_) vim.cmd.edit (_) end,
                _         = T (notify) ("No alt-buffer or oldfile available.", "warn") }
end

function M.gotoMostChangedFile()
        local tgt, errmsg = getMostChangedFile ()
        if errmsg then return notify (errmsg, "warn") end
        return case (tgt) {
                [vim.api.nvim_buf_get_name (0)] = T (notify) ("Already at the most changed file.", "trace"),
                _                               = function(_) vim.cmd.edit (_) end }
end

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
return M
