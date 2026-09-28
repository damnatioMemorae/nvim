local fs   = vim.fs
local api  = vim.api
local lsp  = vim.lsp
local iter = vim.iter
local json = vim.json

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

local function reloadWorkspace(buf)
        iter(lsp.get_clients { bufnr = buf, name = "rust_analyzer" })
            :map((function(client)
                    client.request("rust-analyzer/reloadWorkspace", nil, function(err)
                                           if err then error(tostring(err)) end
                                           vim.notify "Cargo workspace reloaded"
                                   end, 0)
            end))
end

local function isLibrary(fname)
        local user_home    = fs.normalize(vim.env.HOME)
        local cargo_home   = os.getenv "CARGO_HOME" or user_home .. "/.cargo"
        local registry     = cargo_home .. "/registry/src"
        local git_registry = cargo_home .. "/git/checkouts"
        local rustup_home  = os.getenv "RUSTUP_HOME" or user_home .. "/.rustup"
        local toolchains   = rustup_home .. "/toolchains"
        iter { toolchains, registry, git_registry }
            :enumerate()
            :map(function(_, item)
                    if fs.relpath(item, fname) then
                            local clients = lsp.get_clients { name = "rust_analyzer" }
                            return #clients > 0 and clients[#clients].config.root_dir or nil
                    end
            end)
end

return {
        cmd          = { "rust-analyzer" },
        filetypes    = { "rust" },
        root_dir     = function(bufnr, onDir)
                local fname      = api.nvim_buf_get_name(bufnr)
                local reused_dir = isLibrary(fname)
                if reused_dir then
                        onDir(reused_dir)
                        return
                end
                local cargo_crate_dir = fs.root(fname, { "Cargo.toml" })
                local cargo_workspace_root
                if cargo_crate_dir == nil then
                        onDir(fs.root(fname, { "rust-project.json" }) or
                                fs.dirname(fs.find(".git", { path = fname, upward = true })[1]))
                        return
                end
                local cmd = {
                        "cargo",
                        "metadata",
                        "--no-deps",
                        "--format-version",
                        "1",
                        "--manifest-path",
                        cargo_crate_dir .. "/Cargo.toml",
                }
                vim.system(cmd, { text = true }, function(output)
                        if output.code == 0 then
                                if output.stdout then
                                        local result = json.decode(output.stdout)
                                        if result["workspace_root"] then
                                                cargo_workspace_root = fs.normalize(result["workspace_root"])
                                        end
                                end
                                onDir(cargo_workspace_root or cargo_crate_dir)
                        else
                                vim.schedule(function()
                                        vim.notify(("[rust_analyzer] cmd failed with code %d: %s\n%s"):format(
                                                output.code, cmd, output.stderr))
                                end)
                        end
                end)
        end,
        capabilities = { experimental = { serverStatusNotification = true } },
        before_init  = function(initParams, config)
                if config.settings and config.settings["rust-analyzer"] then
                        initParams.initializationOptions = config.settings["rust-analyzer"]
                end
        end,
        on_attach    = function(_, bufnr)
                bcmq(0) "LspCargoReload" { desc = "Reload current cargo workspace" } (function()
                        reloadWorkspace(bufnr)
                end)
        end,
}
