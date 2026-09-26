local o    = vim.o
local bo   = vim.bo
local fn   = vim.fn
local api  = vim.api
local cmd  = vim.cmd
local lsp  = vim.lsp
local diag = vim.diagnostic
local iter = vim.iter

local icons = require "utils.icons".makeIcon "real-icons"

local signature_cache = {}
local function signature(props)
        local row, col = unpack(api.nvim_win_get_cursor(0))
        local buf      = props.buf
        local key      = ("%d:%d:%d"):format(buf, row, col)
        if signature_cache[key] then return signature_cache[key] end
        signature_cache[key] = {}
        local params = function() return lsp.util.make_position_params(0, "utf-8") end
        lsp.buf_request(buf, "textDocument/signatureHelp", params(), function(_, result)
                if result and result.signatures then
                        signature_cache[key] = iter(result.signatures)
                            :map(function(sig) return { sig.label .. " ", group = "Comment" } end)
                            :totable()
                end
                cmd.redrawstatus()
        end)
        return signature_cache[key]
end
local function macro()
        local rec  = fn.reg_recording
        local icon = icons "bin" "extension"
        return { rec() ~= "" and (icon[1] .. " ") or "", group = icon[2] }
end
local function path(props)
        local relhead = fn.fnamemodify(api.nvim_buf_get_name(props.buf), ":~:.:h")
        local arrow   = " " .. Icon.Arrows.rightBig .. " "
        local parts   = vim.split(relhead, "/")
        local icon    = icons "general" "directory"
        return iter(parts)
            :enumerate()
            :map(function(i, item)
                    return {
                            { icon[1],                     group = icon[2] },
                            { " " .. item,                 group = "Comment" },
                            { i < #parts and arrow or " ", group = "Comment" },
                    }
            end)
            :totable()
end
local function diagnostics(props)
        local counts = { error = 0, warn = 0, hint = 0 }
        for _, diagnostic in ipairs(diag.get(props.buf)) do
                match(diagnostic.severity) {
                        [1] = function() counts.error = counts.error + 1 end,
                        [2] = function() counts.warn = counts.warn + 1 end,
                        [4] = function() counts.hint = counts.hint + 1 end,
                }
        end
        return {
                { counts.error .. " ", group = "DiagnosticSignerror" },
                { counts.warn .. " ",  group = "DiagnosticSignwarn" },
                { counts.hint .. " ",  group = "DiagnosticSignhint" },
        }
end
local function ftName(props)
        local filename = fn.fnamemodify(api.nvim_buf_get_name(props.buf), ":t:r")
        return vim.list_extend(
                { { filename, group = "Comment" } },
                bo[props.buf].modified and { { "*", group = "Special" } } or {}
        )
end
local function ftType(props)
        local filetype = fn.fnamemodify(api.nvim_buf_get_name(props.buf), ":e")
        local icon     = icons(filetype) "extension"
        return { icon[1] .. " ", group = icon[2] }
end
local function render(props)
        return {
                { " " },
                { signature(props) },
                { macro() },
                { path(props) },
                { diagnostics(props) },
                { ftType(props) },
                { ftName(props) },
                { " " },
        }
end

return {
        "b0o/incline.nvim",
        event = "BufReadPost",
        init  = function()
                o.laststatus = 0
                o.statusline = " "
        end,
        opts  = {
                debounce_threshold = 0,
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
                render             = render,
        },
}
