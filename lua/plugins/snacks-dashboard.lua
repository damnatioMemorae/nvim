local button = "Function"
local label  = "Comment"
local width  = 46

local pick = function(_)
        return Snacks.picker[_] ()
end

return {
        "folke/snacks.nvim",
        opts = {
                dashboard = {
                        formats  = {
                                key = function(item)
                                        return {
                                                { "[",      hl = "DropBarKindNumber" },
                                                { item.key, hl = "DropBarKindCall" },
                                                { "]",      hl = "DropBarKindNumber" },
                                        }
                                end,
                        },
                        sections = {
                                { -- LOGO
                                        text    = {
                                                {
                                                        [[
  ▄████▄       ░░░░░    ░░░░░    ░░░░░    ░░░░░
 ███▄█▀       ░ ▄░ ▄░  ░ ▄░ ▄░  ░ ▄░ ▄░  ░ ▄░ ▄░
█████  █  █   ░░░░░░░  ░░░░░░░  ░░░░░░░  ░░░░░░░
 █████▄       ░░░░░░░  ░░░░░░░  ░░░░░░░  ░░░░░░░
   ████▀      ░ ░ ░ ░  ░ ░ ░ ░  ░ ░ ░ ░  ░ ░ ░ ░
]],
                                                },
                                                hl = "Title",
                                        },
                                        align   = "center",
                                        padding = 2,
                                },
                                { -- NEW FILE
                                        text    = {
                                                { Icon.Misc.newFile.."  ", hl = button },
                                                { "New file",         hl = label, width = width },
                                                { "[",                hl = button },
                                                { "n",                hl = label },
                                                { "]",                hl = button },
                                        },
                                        key     = "n",
                                        action  = "<cmd> enew <BAR> startinsert <CR>",
                                        padding = 1,
                                        align   = "center",
                                },
                                { -- FILE
                                        text    = {
                                                { Icon.Misc.findFile.."  ", hl = button },
                                                { "Files",             hl = label, width = width },
                                                { "[",                 hl = button },
                                                { "f",                 hl = label },
                                                { "]",                 hl = button },
                                        },
                                        action  = T (pick) "files",
                                        key     = "f",
                                        padding = 1,
                                        align   = "center",
                                },
                                { -- GREP
                                        text    = {
                                                { Icon.Misc.findText.."  ", hl = button },
                                                { "Grep",              hl = label, width = width },
                                                { "[",                 hl = button },
                                                { "w",                 hl = label },
                                                { "]",                 hl = button },
                                        },
                                        action  = T (pick) "grep",
                                        key     = "w",
                                        padding = 1,
                                        align   = "center",
                                },
                                { -- EXPLORE
                                        text    = {
                                                { Icon.Kinds.Folder.."  ", hl = button },
                                                { "Explore",          hl = label, width = width },
                                                { "[",                hl = button },
                                                { "e",                hl = label },
                                                { "]",                hl = button },
                                        },
                                        action  = function() require "mini.files".open () end,
                                        key     = "e",
                                        padding = 1,
                                        align   = "center",
                                },
                                { -- RESTORE SESSION
                                        text    = {
                                                { Icon.Misc.restore.."  ", hl = button },
                                                { "Restore session",  hl = label, width = width },
                                                { "[",                hl = button },
                                                { "s",                hl = label },
                                                { "]",                hl = button },
                                        },
                                        key     = "s",
                                        action  = "<cmd>SessionRestore<CR>",
                                        padding = 1,
                                        align   = "center",
                                },
                                { -- MASON
                                        text    = {
                                                { Icon.Misc.package.."  ", hl = button },
                                                { "Mason",            hl = label, width = width },
                                                { "[",                hl = button },
                                                { "l",                hl = label },
                                                { "]",                hl = button },
                                        },
                                        key     = "m",
                                        action  = function()
                                                require "mason"; vim.cmd "Mason"
                                        end,
                                        padding = 1,
                                        align   = "center",
                                },
                                { -- LAZY
                                        text    = {
                                                { Icon.Misc.package.."  ", hl = button },
                                                { "Lazy",             hl = label, width = width },
                                                { "[",                hl = button },
                                                { "m",                hl = label },
                                                { "]",                hl = button },
                                        },
                                        key     = "l",
                                        action  = "<cmd> Lazy <CR>",
                                        padding = 1,
                                        align   = "center",
                                },
                                { -- UPDATE
                                        text    = {
                                                { Icon.Misc.newPackage.."  ", hl = button },
                                                { "Update plugins",      hl = label, width = width },
                                                { "[",                   hl = button },
                                                { "u",                   hl = label },
                                                { "]",                   hl = button },
                                        },
                                        key     = "u",
                                        action  = "<cmd> Lazy update <CR>",
                                        padding = 1,
                                        align   = "center",
                                },
                                { -- RESTART
                                        text    = {
                                                { Icon.Misc.restore.."  ", hl = button },
                                                { "Restart",          hl = label, width = width },
                                                { "[",                hl = button },
                                                { "r",                hl = label },
                                                { "]",                hl = button },
                                        },
                                        key     = "r",
                                        action  = "<cmd> restart <CR>",
                                        padding = 1,
                                        align   = "center",
                                },
                                { -- QUIT
                                        text    = {
                                                { Icon.Misc.quit.."  ", hl = button },
                                                { "Quit",          hl = label, width = width },
                                                { "[",             hl = button },
                                                { "q",             hl = label },
                                                { "]",             hl = button },
                                        },
                                        key     = "q",
                                        action  = "<cmd> qa <CR>",
                                        padding = 2,
                                        align   = "center",
                                },
                                { -- PANE
                                        pane    = 1,
                                        section = "startup",
                                },
                        },
                },
        },
}
