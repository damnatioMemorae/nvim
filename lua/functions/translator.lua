local function translate(text, target, cb)
        local api_key = vim.env.GOOGLE_TRANSLATE_API_KEY
        if not api_key then return vim.notify ("Google API key not configured", vim.log.levels.ERROR) end
        local url  = "https://translation.googleapis.com/language/translate/v2?key="..api_key
        local body = vim.json.encode { q = text, target = target or "ru", format = "text" }
        vim.net.request ("POST", url, { body = body, headers = { ["Content-Type"] = "application/json" } },
                         function(err, res)
                                 if err then return vim.notify (err, vim.log.levels.ERROR) end
                                 local ok, result = pcall (vim.json.decode, res.body)
                                 if not ok then return vim.notify ("Invalid API response", vim.log.levels.ERROR) end
                                 if result.error then return vim.notify (result.error.message, vim.log.levels.ERROR) end
                                 local translated = result.data.translations[1].translatedText
                                 cb (translated)
                         end)
end

kmq { "<leader>G", function()
        local _start = vim.fn.getpos "'<"
        local _end   = vim.fn.getpos "'>"
        local lines  = vim.api.nvim_buf_get_text (0, _start[2] - 1, _start[3] - 1, _end[2] - 1, _end[3], {})
        local text   = table.concat (lines, "\n")
        translate (text, "ru", function(result) vim.notify (result) end)
end, desc = "Translate selection to Russian", mode = "x" }
