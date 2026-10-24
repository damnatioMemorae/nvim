local o    = vim.o
local v    = vim.v
local bo   = vim.bo
local fn   = vim.fn
local api  = vim.api
local diag = vim.diagnostic

local s_gap     = 2
local signature = require "functions.signature".getSignatureChunks

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

---@param tag string
---@param value any
---@param noGap? boolean
local function getComponent(tag, value, noGap)
        if value == nil or value == "" or value == 0 then return "" end
        local gap = noGap and 0 or s_gap
        return "%#"..tag.."#"..tostring (value)..string.rep (" ", gap)
end
local function getMode() ---@diagnostic disable-line: unused-local
        local mode   = api.nvim_get_mode ().mode
        local groups = {
                ["n"]   = "N",
                ["i"]   = "I",
                ["v"]   = "V",
                ["V"]   = "V",
                ["\22"] = "v",
                ["c"]   = "C",
                ["s"]   = "S",
                ["S"]   = "S",
                ["x"]   = "x",
                ["\19"] = "s",
                ["R"]   = "R",
                ["r"]   = "p",
                ["rm"]  = "m",
                ["Rv"]  = "v",
                ["r?"]  = "c",
                ["!"]   = "s",
                ["t"]   = "T",
        }
        return " "..(groups[mode] or "unknown"):upper ()
end
local function getBranch()
        if fn.isdirectory ".git" == 0 then return "" end
        local branch = fn.systemlist { "git", "branch", "--show-current" }[1]
        if not branch or branch == "" then return "" end
        return " "..branch
end
local function getDiff()
        if fn.isdirectory ".git" == 0 then return "" end
        local file = fn.expand "%:p"
        if file == "" then return "" end
        local output = fn.systemlist { "git", "diff", "--numstat", "--", file }
        if v.shell_error ~= 0 or #output == 0 then return "" end
        local added   = 0
        local removed = 0
        for _, line in ipairs (output) do
                local a, r = line:match "^(%d+)%s+(%d+)%s+"
                if a and r then
                        added   = added + tonumber (a)
                        removed = removed + tonumber (r)
                end
        end
        if added == 0 and removed == 0 then return "" end
        local changed = math.min (added, removed)
        return string.format ("%%#DiffAdd#+%d %%#DiffChange#~%d %%#DiffDelete#-%d", added, changed, removed)
end
local function getModified()
        if bo.filetype == "TelescopePrompt" then return "" end
        return bo.modified and "*" or ""
end
local function getDiagnostic(severity)
        local count = diag.count (0, { severity = severity })
        return count[severity] or 0
end
local function componentSeparator()
        return "%="
end

function _G.statusline()
        local severity = diag.severity
        return table.concat {
                -- getComponent("StatusMode", getMode()),
                signature (),
                getComponent ("Title", getBranch ()),
                getDiff (),
                componentSeparator (),
                getComponent ("StatusSaved", getModified ()),
                getComponent ("DiagnosticSignError", getDiagnostic (severity.ERROR)),
                getComponent ("DiagnosticSignWarn", getDiagnostic (severity.WARN)),
                getComponent ("DiagnosticSignHint", getDiagnostic (severity.HINT)),
        }
end

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
o.statusline = "%!v:lua.statusline()"
