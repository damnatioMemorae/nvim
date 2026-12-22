local lazypath = vim.fn.stdpath "data".."/lazy/lazy.nvim"
if not vim.uv.fs_stat (lazypath) then
        local repo = "https://github.com/folke/lazy.nvim.git"
        local args = { "git", "clone", "--filter=blob:none", "--branch=stable", repo, lazypath }
        local out  = vim.system (args):wait ()
        if out.code == 0 then return end
        vim.api.nvim_echo ({ { "Failed to clone lazy.nvim:\n"..out.stderr, "ErrorMsg" } }, true, {})
        vim.fn.getchar ()
        os.exit (1)
end
vim.opt.runtimepath:prepend (lazypath)

require "lazy".setup {
        spec             = { import = "plugins" },
        defaults         = { lazy = true },
        dev              = { patterns = { "nvim" }, path = vim.g.localRepos, fallback = true },
        -- install          = { colorscheme = { "catppuccin-mocha" } },
        install          = { colorscheme = { "darkpuccin" } },
        git              = { log = { "--since=4 days ago" } },
        ui               = {
                title       = " lazy.nvim ",
                wrap        = true,
                backdrop    = vim.g.backdrop,
                border      = Border.Default.None,
                pills       = false,
                size        = { width = 0.80, height = 0.9 },
                custom_keys = {
                        ["<localleader>l"] = false,
                        ["<localleader>t"] = false,
                        ["<localleader>i"] = false,
                        ["gi"]             = { function(plug)
                                local url    = plug.url:gsub ("%.git$", "")
                                local line   = vim.api.nvim_get_current_line ()
                                local issue  = line:match "#(%d+)"
                                local commit = line:match (("%x"):rep (6).."+")
                                if issue then vim.ui.open (url.."/issues/"..issue) end
                                if commit then vim.ui.open (url.."/commit/"..commit) end
                        end, desc = "Open issue/commit" },
                },
        },
        checker          = { enabled = true, frequency = 60 * 60 * 24 * 7 },
        diff             = { cmd = "browser" },
        change_detection = { enabled = true, notify = false },
        readme           = { enabled = true, skip_if_doc_exists = false },
}

local function checkForDuplicateKeys()
        local already_mapped = {}
        local function check(mode, lhs)
                already_mapped[mode] = already_mapped[mode] or {}
                if not already_mapped[mode][lhs] then
                        already_mapped[mode][lhs] = true
                        return
                end
                local msg = ("Duplicate keymap: %s (%s)"):format (lhs, mode)
                vim.notify (msg, vim.log.levels.WARN, { timeout = 2000 })
        end
        local function checkKey(key)
                if key.ft then return end
                local lhs   = key[1] or key
                local modes = type (key.mode) == "table" and key.mode or { key.mode or "n" }
                foreach (modes) (function(_) check (_, lhs) end)
        end

        vim.iter (require "lazy".plugins ())
            :filter (function(plugin) return plugin.keys ~= nil end)
            :each (function(_) foreach (_.keys) (checkKey) end)
end

vim.defer_fn (checkForDuplicateKeys, 4000)
hlq "" { "LazyNormal", "Normal" }
