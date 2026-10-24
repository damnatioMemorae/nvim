return {
        "nvim-mini/mini.surround",
        version = false,
        event   = "BufReadPost",
        opts    = {
                custom_surroundings    = {
                        ["-"] = {
                                input  = { "-" },
                                output = { left = "--".."[[", right = "--".."]]" },
                        },
                },
                highlight_duration     = 1000,
                n_lines                = 80,
                silent                 = true,
                search_method          = "cover_or_next",
                respect_selection_type = true,
                mappings               = {
                        add            = "ss",
                        delete         = "sd",
                        highlight      = "",
                        replace        = "sS",
                        update_n_lines = "sn",
                        suffix_last    = "h",
                        suffix_next    = "l",
                },
        },
}
