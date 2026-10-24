return {
        "antosha417/nvim-lsp-file-operations",
        event        = "LspAttach",
        dependencies = { "nvim-lua/plenary.nvim" },
        opts         = {
                auto_save  = true,
                operations = {
                        didCreateFiles  = true,
                        didDeleteFiles  = true,
                        didRenameFiles  = true,
                        willCreateFiles = true,
                        willDeleteFiles = true,
                        willRenameFiles = true,
                },
        },
}
