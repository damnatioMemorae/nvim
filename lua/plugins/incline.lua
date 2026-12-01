local icons = require "plugins.real-icons".makeIcon

local g    = vim.g
local o    = vim.o
local bo   = vim.bo
local fn   = vim.fn
local api  = vim.api
local diag = vim.diagnostic
local iter = vim.iter
--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

local function macro()
        local rec  = fn.reg_recording ()
        local icon = icons "exe" "extension"
        return { rec ~= "" and (icon.text.." ") or "", group = icon.hl }
end
local function path(props)
        local relhead = fn.fnamemodify (api.nvim_buf_get_name (props.buf), ":~:.:h")
        local arrow   = " "..Icon.Arrows.rightBig.." "
        local parts   = vim.split (relhead, "/")
        local icon    = icons "general" "directory"
        return iter (parts)
            :enumerate ()
            :map (function(i, item)
                    return { ---@diagnostic disable-line: missing-return-value
                            { icon.text,                   group = icon.hl },
                            { " "..item,                   group = "Comment" },
                            { i < #parts and arrow or " ", group = "Comment" } }
            end)
            :totable ()
end
local function diagnostics(props)
        local counts = { error = 0, warn = 0, hint = 0 }
        iter (diag.get (props.buf)):map (function(_) ---@param _ vim.Diagnostic
                return case (_.severity) {
                        [1] = function() counts.error = counts.error + 1 end,
                        [2] = function() counts.warn = counts.warn + 1 end,
                        [4] = function() counts.hint = counts.hint + 1 end }
        end)
        return {
                { "[",  group = "Comment" },
                g.submap == "" and (g.diag and {
                        { counts.error.." ", group = "DiagnosticSignError" },
                        { counts.warn.." ",  group = "DiagnosticSignWarn" },
                        { counts.hint,       group = "DiagnosticSignHint" },
                } or { "-diag", group = "" }) or { g.submap, group = "OkMsg" },
                { "] ", group = "Comment" },
        }
end
local function fName(props)
        local filename = { { fn.fnamemodify (api.nvim_buf_get_name (props.buf), ":t:r"), group = "Comment" } }
        local modified = bo[props.buf].modified and { { "*", group = "Special" } }
        return vim.list_extend (filename, modified or {})
end
local function fType(props)
        local filetype = fn.fnamemodify (api.nvim_buf_get_name (props.buf), ":e")
        local icon     = icons (filetype) "extension"
        return { icon.text.." ", group = icon.hl }
end
local function render(props)
        return {
                { " " },
                { require "functions.signature".getSignatureChunks () },
                { path (props) },
                { diagnostics (props) },
                { fType (props) },
                { fName (props) },
                { " " },
                { macro () },
        }
end

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
return {
        "b0o/incline.nvim",
        enabled = true,
        event   = "BufReadPost",
        init    = function()
                o.statusline = " "
                o.laststatus = 0
        end,
        opts    = {
                render             = render,
                debounce_threshold = { rising = 1, falling = 1 },
                hide               = { only_win = false },
                window             = {
                        padding = 0,
                        margin  = { horizontal = 0 },
                        overlap = { winbar = true },
                        width   = "fit",
                },
                highlight          = {
                        groups = {
                                InclineNormal   = { default = true, group = "PmenuDoc" },
                                InclineNormalNC = { default = true, group = "PmenuDoc" },
                        },
                },
        },
}
