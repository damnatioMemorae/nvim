local g   = vim.g
local o   = vim.o
local fn  = vim.fn
local cmd = vim.cmd
local api = vim.api

---@param name string
---@return fun(opts: vim.api.keyset.highlight)
local function h(name)
        return function(opts) api.nvim_set_hl(0, name, opts) end
end

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
local M = {}
--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

cmd "highlight clear"

if fn.exists "syntax_on" then
        cmd "syntax reset"
end

o.termguicolors = true
g.colors_name   = "darkppuccin"

M.colors = {
        ivory              = "#dce0e8",
        spark              = "#add8e6",
        rosewater          = "#f5e0dc",
        flamingo           = "#f2cdcd",
        pink               = "#f5c2e7",
        mauve              = "#cba6f7",
        red                = "#f38ba8",
        maroon             = "#eba0ac",
        peach              = "#fab387",
        yellow             = "#f9e2af",
        green              = "#a6e3a1",
        teal               = "#94e2d5",
        sky                = "#89dceb",
        sapphire           = "#74c7ec",
        blue               = "#89b4fa",
        lavender           = "#b4befe",
        text               = "#cdd6f4",
        subtext1           = "#bac2de",
        subtext0           = "#a6adc8",
        overlay2           = "#9399b2",
        overlay1           = "#7f849c",
        overlay0           = "#6c7086",
        surface2           = "#585b70",
        surface1           = "#45475a",
        surface0           = "#313244",
        base               = "#1e1e2e",
        mantle0            = "#191927",
        mantle1            = "#14141f",
        crust0             = "#0e0e16",
        crust1             = "#11111b",
        teal_transparent   = "#273741",
        sky_transparent    = "#29383c",
        green_transparent  = "#2c3932",
        yellow_transparent = "#3d3835",
        red_transparent    = "#3c2733",
}

local colors = M.colors

g.terminal_color_0          = colors.crust0
g.terminal_color_1          = colors.red
g.terminal_color_2          = colors.green
g.terminal_color_3          = colors.yellow
g.terminal_color_4          = colors.lavender
g.terminal_color_5          = colors.pink
g.terminal_color_6          = colors.sky
g.terminal_color_7          = colors.text
g.terminal_color_8          = colors.base
g.terminal_color_9          = colors.maroon
g.terminal_color_10         = colors.green
g.terminal_color_11         = colors.peach
g.terminal_color_12         = colors.sapphire
g.terminal_color_13         = colors.mauve
g.terminal_color_14         = colors.teal
g.terminal_color_15         = colors.subtext0
g.terminal_color_background = colors.crust0
g.terminal_color_foreground = colors.text

---- COMMENTS ------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

local comment = hlq "@comment."
comment
{ "todo", { fg = colors.crust0, bg = colors.rosewater, italic = true, bold = true } }     -- TODO:
    { "note", { fg = colors.crust0, bg = colors.blue, italic = true, bold = true } }      -- NOTE: XXX:
    { "hint", { fg = colors.crust0, bg = colors.sky, italic = true, bold = true } }       -- HINT: WIP:
    { "warning", { fg = colors.crust0, bg = colors.yellow, italic = true, bold = true } } -- WARNING:
    { "error", { fg = colors.crust0, bg = colors.red, italic = true, bold = true } }      -- FIXME:
    { "code", { fg = colors.teal, bg = colors.base, italic = false, bold = false } }      -- `code`
    { "url", { link = "@markup.link.url" } }                                              -- https://google.com
    { "bold", { fg = colors.surface2, bold = true } }                                     -- BOLD

---- DIANGOSTICS ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------

local Diagnostic = hlq "Diagnostic"
Diagnostic
{ "Error", { fg = colors.red } }
    { "Warn", { fg = colors.yellow } }
    { "Info", { fg = colors.sky } }
    { "Hint", { fg = colors.teal } }
    { "Ok", { fg = colors.green } }

local DiagnosticSign = hlq "DiagnosticSign"
DiagnosticSign
{ "Error", { fg = colors.red } }
    { "Warn", { fg = colors.yellow } }
    { "Info", { fg = colors.sky } }
    { "Hint", { fg = colors.teal } }
    { "Ok", { fg = colors.green } }

local DiagnosticUnderline = hlq "DiagnosticUnderline"
DiagnosticUnderline
{ "Error", { bg = colors.mantle0 } }
    { "Warn", { bg = colors.mantle0 } }
    { "Info", { bg = colors.mantle0 } }
    { "Hint", { bg = colors.mantle0 } }
    { "Ok", { bg = colors.mantle0 } }

local DiagnosticVirtualText = hlq "DiagnosticVirtualText"
DiagnosticVirtualText
{ "Error", { fg = colors.red, bg = colors.red_transparent } }
    { "Warn", { fg = colors.yellow, bg = colors.yellow_transparent } }
    { "Info", { fg = colors.sky, bg = colors.sky_transparent } }
    { "Hint", { fg = colors.teal, bg = colors.teal_transparent } }
    { "Ok", { fg = colors.green, bg = colors.green_transparent } }

local Symbol = hlq "Symbol"
Symbol
{ "Def", { fg = colors.spark, bg = colors.crust0 } }
    { "Ref", { fg = colors.red, bg = colors.crust0 } }
    { "Imp", { fg = colors.teal, bg = colors.crust0 } }

h "DiagnosticUnnecessary" { link = "Dimmed" }
h "DiagnosticDeprecated" { strikethrough = true }
--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

_linq
"DiagnosticDeprecated"
    "LspAbbrDeprecated"

_linq
"DiagnosticVirtualTextOk"
    "DiffAdd"
    "@diff.plus"

_linq
"DiagnosticVirtualTextWarn"
    "DiffChange"
    "@diff.delta"

_linq
"DiagnosticVirtualTextError"
    "DiffDelete"
    "@diff.minus"

_linq
"DiagnosticVirtualTextInfo"
    "DiffText"
    "DiffTextAdd"

_linq
"DiagnosticError"
    "DiagnosticVirtualLinesError"
    "DiagnosticFloatingError"
    "DiagnosticSignError"
    "SpellBad"
    "Removed"

_linq
"DiagnosticWarn"
    "DiagnosticVirtualLinesWarn"
    "DiagnosticFloatingWarn"
    "DiagnosticSignWarn"
    "SpellCap"
    "WarningMsg"
    "Changed"

_linq
"DiagnosticInfo"
    "DiagnosticVirtualLinesInfo"
    "DiagnosticFloatingInfo"
    "DiagnosticSignInfo"
    "SpellRare"

_linq
"DiagnosticHint"
    "DiagnosticVirtualLinesHint"
    "DiagnosticFloatingHint"
    "DiagnosticSignHint"

_linq
"DiagnosticOk"
    "DiagnosticVirtualLinesOk"
    "DiagnosticFloatingOk"
    "DiagnosticSignOk"
    "OkMsg"
    "ModeMsg"
    "SpellLocal"
    "Added"

---- SEARCH --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
h "Search" { bg = colors.yellow_transparent }
h "CurSearch" { fg = colors.crust0, bg = colors.yellow, bold = true }
--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

_linq --> colors.yellow,
"CurSearch"
    "IncSearch"
    "Substitute"
    "MCursor"

---- GENERAL -------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
h "Normal" { bg = colors.crust0 }
h "NormalFloat" { bg = colors.base }
h "NonText" { fg = colors.surface0 }
h "Dimmed" { dim = true }
-- h "Dimmed" { fg = colors.surface0 }
h "Underlined" { underline = true }
h "Todo" { fg = colors.rosewater }
h "Directory" { fg = colors.ivory }
h "Visual" { bg = colors.surface0 }
h "CursorLine" { fg = "NONE", bg = "NONE" }
h "CursorLineNr" { fg = colors.ivory }
h "Border" { fg = colors.crust0, bg = colors.crust0 }
-- h "FloatBorder" { fg = colors.crust1, bg = colors.crust1 }
h "Backdrop" { bg = "#000000" }
h "FoldTextInner" { fg = colors.surface2 }
h "StatusLine" { bg = colors.mantle0 }
h "QfText" { fg = colors.subtext0 }
--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

_linq --> Special
"Title"
    "FloatTitle"
    "FloatFooter"

_linq --> Special
"NormalFloat"
    "FloatBorder"

_linq --> NONE
"CursorLine"
    "Folded"

_linq --> colors.crust0
"Normal"
    "NormalNC"
    "Ignore"
    "StdoutMsg"
    "WinBar"

_linq --> colors.surface1
"NonText"
    "LineNr"
    "SignColumn"
    "ComplHint"
    "Whitespace"
    "WinSeparator"
    "EndOfBuffer"

_linq --> colors.surface0
"Visual"
    "ColorColumn"
    "CursorColumn"
    "LspReferenceText"
    "QuickFixLine"
    "SnippetTabstop"
    "SnippetTabstopActive"
    "VisualNOS"
    "PmenuSel"
    "PmenuThumb"
    "MatchParen"

_linq --> Normal
"StatusLine"
    "StatusLineTerm"
    "MsgSeparator"
    "StatusLineNC"

_linq --> StatusLine
"WinSeparator"
    "VertSplit"

_linq --> StatusLine
"StatusLineNC"
    "TabLine"
    "StatusLineTermNC"

_linq --> Normal
"WinBar"
    "WinBarNC"

_linq --> NonText
"SignColumn"
    "CursorLineSign"

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
h "LspInlayHint" { fg = colors.surface2, bg = colors.base }
--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

_linq --> Visual
"LspReferenceText"
    "LspReferenceRead"
    "LspReferenceTarget"
    "LspReferenceWrite"
    "LspSignatureActiveParameter"

---- PMENU ---------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
local Pmenu = hlq "Pmenu"
Pmenu
{ "", { bg = colors.mantle1 } }
    { "Doc", { bg = colors.base } }
    { "Match", { fg = colors.yellow } }

local FloatShadow = hlq "FloatShadow"
FloatShadow
{ "", { bg = colors.surface1, blend = 80 } }
    { "Through", { bg = colors.surface1, blend = 100 } }
--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

_linq --> colors.crust1
"Pmenu"
    "PmenuBorder"
    "PmenuExtra"
    "PmenuKind"

_linq --> Visual
"PmenuSel"
    "PmenuKindSel"
    "PmenuExtraSel"

_linq --> colors.yellow
"PmenuMatch"
    "PmenuMatchSel"

_linq --> Pmenu
"FloatShadow"
    "PmenuShadow"

_linq --> Pmenu
"FloatShadowThrough"
    "PmenuShadowThrough"

---- SYNTAX --------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
hlq
""
    { "Conditional", { fg = colors.sapphire, italic = true } }
    { "Identifier", { fg = colors.lavender } }
    { "Delimiter", { fg = colors.surface2 } }
    { "Operator", { fg = colors.sapphire } }
    { "Comment", { fg = colors.surface2 } }
    { "Function", { fg = colors.ivory } }
    { "Constant", { fg = colors.peach } }
    { "Keyword", { fg = colors.yellow, italic = true } }
    { "Special", { fg = colors.pink } }
    { "PreProc", { fg = colors.pink } }
    { "String", { fg = colors.green } }
    { "Type", { fg = colors.mauve } }
    { "Conceal", { fg = "NONE", bg = "NONE" } }
    { "Statement", { fg = colors.red } }
    { "Error", { fg = colors.red } }
    { "Label", { fg = colors.red } }
-------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

_linq --> colors.sapphire
"Conditional"
    "Repeat"
    "@conditional"
    "@keyword.conditional"
    "@keyword.repeat"

_linq --> colors.lavender
"Identifier"
    "NvimIdentifier"
    "@property"

_linq --> colors.sapphire
"Operator"
    "NvimAssignment"
    "NvimOperator"
    "@operator"
    "@keyword.operator"
    "@lsp.type.operator"

_linq --> colors.surface2
"Delimiter"
    "NvimParenthesis"
    "NvimColon"
    "NvimComma"
    "NvimArrow"
    "@punctuation"

_linq --> colors.surface2
"Comment"
    "LspCodeLens"
    "MoreMsg"
    "@comment"
    "@lsp.type.comment"

_linq --> colors.yellow
"Keyword"
    "@keyword"
    "@lsp.type.keyword"

_linq --> colors.mauve
"Type"
    "Typedef"
    "Structure"
    "StorageClass"
    "NvimNumberPrefix"
    "NvimOptionSigil"
    "@type"

_linq --> colors.ivory
"Function"
    "@function"
    "@keyword.function"
    "@variable.member"
    "@namespace"
    "@lsp.type.namespace"

_linq --> colors.peach
"Constant"
    "Number"
    "Boolean"
    "@constant"
    "@boolean"
    "@number"

_linq --> colors.green
"String"
    "NvimString"
    "@string"

_linq --> colors.pink
"Special"
    "Title"
    "Character"
    "SpecialKey"
    "Tag"
    "SpecialComment"
    "SpecialChar"
    "Debug"
    "@tag"
    "@attribute"
    "@constructor"
    "@punctuation.special"
    "@variable.builtin"
    "@module.builtin"

_linq --> colors.pink
"PreProc"
    "Include"
    "Define"
    "Macro"
    "PreCondit"
    "@keyword.include"
    "@lsp.type.macro"

_linq --> colors.red
"Error"
    "NvimInvalid"
    "NvimInternalError"
    "ErrorMsg"
    "@error"

_linq --> colors.red
"Label"
    "@variable"
    "@variable.parameter"
    "@variable.parameter.builtin"
    "@lsp.type.variable"
    "@lsp.type.parameter"

_linq --> colors.red
"Statement"
    "Exception"
    "@keyword.return"
    "@keyword.exception"

_linq --> Type
"Structure"
    "@struct"
    "@structure"
    "@module"
    "@lsp.type.struct"

_linq --> Special
"SpecialChar"
    "NvimRegister"
    "NvimRegister"
    "luaSpecial"
    "QfLineNr"
    "@string.special"

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

_linq --> Conceal
"@conceal"
    "@conceal.heading.1"
    "@conceal.heading.2"
    "@conceal.heading.3"
    "@conceal.heading.4"
    "@conceal.heading.5"
    "@conceal.heading.6"
    "@conceal.unchecked"
    "@conceal.checked"
    "@conceal.list"

_linq --> Constant
"@constant"
    "@function.builtin"
    "@constant.builtin"
    "@constant.macro"
    "@enum"
    "@enumMember"
    "@lsp.type.enum"
    "@lsp.type.enumMember"

_linq --> Type
"@tag"
    "@tag.builtin"
    "@tag.delimiter"
    "@tag.attribute"
    "@attribute.builtin"

_linq --> Number
"@number"
    "@number.float"
    "@lsp.type.number"

_linq --> Type
"@type"
    "@type.builtin"
    "@type.qualifier"
    "@type.builtin.luadoc"
    "@lsp.type.type"

_linq --> Function
"@function"
    "@method"
    "@function.macro"
    "@function.method"
    "@function.method.call"
    "@lsp.type.function"
    "@lsp.type.method"

_linq --> Special
"@attribute"
    "@attribute.builtin"

_linq --> Character
"@character"
    "@character.special"

_linq --> Identifier
"@property"
    "@field"
    "@lsp.type.property"

_linq --> SpecialChar
"@string.special"
    "@string.regex"
    "@string.escape"
    "@string.special.url"
    "@lsp.type.string"

-- "@markup"
-- "@markup.heading"                    = { link      = "Title"          },
-- "@markup.heading.1.delimiter.vimdoc"
-- "@markup.heading.1.markdown"         = { fg        = colors.ivory,    bg        = colors.base, bold = false },
-- "@markup.heading.2.delimiter.vimdoc"
-- "@markup.heading.2.markdown"         = { fg        = colors.subtext1, bg        = colors.base, bold = false },
-- "@markup.heading.3.markdown"         = { fg        = colors.overlay2, bg        = colors.base, bold = false },
-- "@markup.heading.4.markdown"         = { fg        = colors.overlay1, bg        = colors.base, bold = false },
-- "@markup.heading.5.markdown"         = { fg        = colors.overlay0, bg        = colors.base, bold = false },
-- "@markup.heading.6.markdown"         = { fg        = colors.surface2, bg        = colors.base, bold = false },
-- "@markup.italic"
-- "@markup.italic.markdown_inline"     = { underline = true             },
-- "@markup.link"                       = { link      = "Underlined"     },
-- "@markup.link.label.markdown_inline" = { fg        = colors.spark,    underline = true         },
-- "@markup.link.url"
-- "@markup.list"
-- "@markup.raw"                        = { fg        = colors.teal      },
-- "@markup.strikethrough"
-- "@markup.strong"
-- "@markup.underline"

-- "@lsp"
-- "@lsp.mod.deprecated"
-- "@lsp.type.class"
-- "@lsp.type.decorator"
-- "@lsp.type.event"
-- "@lsp.type.interface"
-- "@lsp.type.modifier"
-- "@lsp.type.regexp"
-- "@lsp.type.typeParameter"

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
return M
