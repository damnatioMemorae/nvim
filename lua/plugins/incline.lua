local icons = require "plugins.real-icons".makeIcon
--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

local function macro()
        local rec  = vim.fn.reg_recording ()
        local icon = icons "exe" "extension"
        return { rec ~= "" and (icon.text.." ") or "", group = icon.hl }
end
local function path(props)
        local relhead = vim.fn.fnamemodify (vim.api.nvim_buf_get_name (props.buf), ":~:.:h")
        local arrow   = " "..Icon.Arrows.rightBig.." "
        local parts   = vim.split (relhead, "/")
        local icon    = icons "general" "directory"
        return map (parts) (function(_, i)
                return {
                        { icon.text,                   group = icon.hl },
                        { " ".._,                      group = "Comment" },
                        { i < #parts and arrow or " ", group = "Comment" } }
        end)
end
local function diagnostics(props)
        local counts = { error = 0, warn = 0, hint = 0 }
        map (vim.diagnostic.get (props.buf)) (function(_)
                return case (_.severity) {
                        [1] = function() counts.error = counts.error + 1 end,
                        [2] = function() counts.warn = counts.warn + 1 end,
                        [4] = function() counts.hint = counts.hint + 1 end }
        end)
        return {
                { "[", group = "Comment" },
                vim.g.submap == "" and (vim.g.diag and {
                        { counts.error.." ", group = "DiagnosticSignError" },
                        { counts.warn.." ",  group = "DiagnosticSignWarn" },
                        { counts.hint,       group = "DiagnosticSignHint" },
                } or { "...", group = "" }) or { vim.g.submap, group = "Constant" },
                { "]", group = "Comment" } }
end
local function fName(props)
        local filename = { { vim.fn.fnamemodify (vim.api.nvim_buf_get_name (props.buf), ":t:r"), group = "Comment" } }
        local modified = vim.bo[props.buf].modified and { { "*", group = "Special" } }
        return vim.list_extend (filename, modified or {})
end
local function fType(props)
        local filetype = vim.fn.fnamemodify (vim.api.nvim_buf_get_name (props.buf), ":e")
        local icon     = icons (filetype) "extension"
        return { icon.text.." ", group = icon.hl }
end
local function mcursors(props)
        local ns      = vim.api.nvim_create_namespace "nvim.multicursor"
        local cursors = vim.api.nvim_buf_get_extmarks (props.buf, ns, 0, -1)
        return {
                { "[",      group = "Comment" },
                { #cursors, group = "String" },
                { "]",      group = "Comment" } }
end
local function render(props)
        return {
                { " " },
                { require "functions.signature".getSignatureChunks () },
                { path (props) },
                { mcursors (props) },
                { diagnostics (props) },
                { " " },
                { fType (props) },
                { fName (props) },
                { " " },
                { macro () } }
end

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
return {
        "b0o/incline.nvim",
        event = "BufReadPost",
        init  = function()
                vim.o.statusline = " "
                vim.o.laststatus = 0
        end,
        opts  = {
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
