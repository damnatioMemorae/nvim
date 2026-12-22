local ensure_installed = {
        "openscad-lsp",
        "openscad-language-server",
        "shfmt",
        "shellcheck",
        "bash-language-server",
        "clangd",
        "clang-format",
        "json-lsp",
        "superhtml",
        "prettier",
        "vim-language-server",
        "lua-language-server",
        -- "emmylua-codeformat",
        -- "emmylua_ls",
        "hlint",
        "ormolu",
        "elixir-ls",
        "gdscript-formatter",
        "gdtoolkit",
        "fish-lsp",
        "tree-sitter-cli",
        "yaml-language-server",
}

---@param msg string
---@param level "info"|"warn"|"error"|"debug"|"trace"
---@param opts? table
local function notify(msg, level, opts)
        if not opts then opts = {} end
        opts.title = "Mason"
        opts.icon  = Icon.Misc.package
        vim.notify (msg, vim.log.levels[level:upper ()], opts)
end

local function enableLsps()
        local installed_packs  = require "mason-registry".get_installed_packages ()
        local lsp_config_names = vim.iter (installed_packs)
            :fold ({}, function(acc, pack)
                    table.insert (acc, pack.spec.neovim and pack.spec.neovim.lspconfig) ---@diagnostic disable-line: undefined-field
                    return acc
            end)
        vim.lsp.enable (lsp_config_names)
end

---@param pack { name: string, install: function }
---@param version? string
local function installOrUpdate(pack, version)
        local mode = version and ("updating to %s"):format (version) or "installing"
        local msg  = ("[%s] %s…"):format (pack.name, mode)
        notify (msg, "info", { id = "mason.install" })
        pack:install ({ version = version }, function(success, error)
                if not success then
                        mode = version and "update" or "install"
                        msg  = ("[%s] failed to %s: %s"):format (pack.name, mode, error)
                        vim.schedule (T (notify) (msg, "error", { id = "mason.install" }))
                end
                mode = version and ("updated to %s"):format (version) or "installed"
                msg  = ("[%s] %s "):format (pack.name, mode)
                vim.schedule (T (notify) (msg, "info", { id = "mason.install" }))
        end)
end

local function syncPackages()
        local mason_reg = require "mason-registry"
        mason_reg.refresh (function(ok, _)
                assert (ok, "Could not refresh mason registry.")
                map (ensure_installed) (function(_)
                        if not mason_reg.has_package (_) then
                                local msg = ("No package [%s] available."):format (_)
                                return vim.notify (msg, vim.log.levels.WARN, { title = "mason" })
                        end
                        local pack = mason_reg.get_package (_)
                        if not pack:is_installed () then return installOrUpdate (pack) end
                        local latest_version = pack:get_latest_version ()
                        local version        = pack:get_installed_version ()
                        if latest_version ~= version then installOrUpdate (pack, latest_version) end
                end)
                assert (#ensure_installed > 10, "< 10 mason packages, aborting uninstalls.")
                local installed_packages = mason_reg.get_installed_package_names ()
                map (installed_packages) (function(_)
                        if vim.tbl_contains (ensure_installed, _) then return end
                        mason_reg.get_package (_):uninstall ({}, function(success, error)
                                local lvl = success and "info" or "error"
                                local msg = success and ("[%s] uninstalled."):format (_)
                                    or ("[%s] failed to uninstall: %s"):format (_, error)
                                notify (msg, lvl)
                        end)
                end)
        end)
end

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
return {
        "mason-org/mason.nvim",
        event  = "BufReadPre",
        keys   = { { "<leader>m", vim.cmd.Mason, desc = "Mason Home" } },
        opts   = {
                registries = { "github:mason-org/mason-registry" },
                ui         = {
                        border   = Border.Default.None,
                        height   = 0.9,
                        width    = 0.8,
                        backdrop = vim.g.backdrop,
                        icons    = {
                                package_installed   = Icon.Misc.package_installed,
                                package_pending     = Icon.Misc.package_pending,
                                package_uninstalled = Icon.Misc.package_uninstalled,
                        },
                        keymaps  = {
                                apply_language_filter = "F",
                                uninstall_package     = "x",
                                toggle_help           = "?",
                                toggle_package_expand = "<Tab>",
                        },
                },
        },
        config = function(_, opts)
                vim.env.npm_config_cache = vim.env.HOME.."/.cache/npm"
                require "mason".setup (opts)
                enableLsps ()
                vim.defer_fn (syncPackages, 1000)
                hlq "Mason"
                { "Error", "DiagnosticError" }
                    { "Muted", "Comment" }
                    { "Highlight", "DiagnosticError" }
                    { "HighlightSecondary", "Structure" }
                    { "Backdrop", "Backdrop" }
                    { "MutedBlock", "LspInlayHint" }
                    { "HighlightBlock", "CurSearch" }
                    { "HighlightBlockSecondary", "Search" }
                    { "Heading", "Directory" }
                    { "Doc", "Comment" }
                    { "Pod", "Comment" }
                    { "Header", "Border" }
                    { "MutedBlockBold", "LspInlayHint" }
                    { "HeaderSecondary", "Search" }
                    { "HighlightBlockBold", "CurSearch" }
                    { "Warning", "DiagnosticWarn" }
                    { "Link", "Special" }
                    { "HighlightBlockBoldSecondary", "Search" }
                    { "Normal", "Normal" }
        end,
}
