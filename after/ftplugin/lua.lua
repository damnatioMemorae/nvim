abbr "==" "==="
abbr "--" "//"
abbr "end" "fi"
abbr "return" "ret"
abbr "local" "const"
abbr "local" "let"
abbr "~=" "!="
abbr "~=" "!=="
abbr "~=" "=~"
abbr "function" "fu"
abbr "function" "lb"

---@param sign "+"|"-"
local function plusPlusMinusMinus(sign)
        local row, col           = unpack (vim.api.nvim_win_get_cursor (0))
        local text_before_cursor = vim.api.nvim_get_current_line ():sub (col - 1, col)
        if not text_before_cursor:find ("%a%"..sign) then
                return vim.api.nvim_feedkeys (sign, "n", true)
        end
        local line    = vim.api.nvim_get_current_line ()
        local updated = line:gsub ("(%w+)%"..sign, "%1 = %1 "..sign.." 1")
        local diff    = #updated - #line
        vim.api.nvim_set_current_line (updated)
        vim.api.nvim_win_set_cursor (0, { row, col + diff })
end

---- AUTO-COMMA FOR TABLES -----------------------------------------------------------------------------------------------------------------------------------------------------------------
auq "TextChangedI" {
        desc     = "User (buffer-specific): auto-comma for tables",
        buffer   = 0,
        group    = vim.api.nvim_create_augroup ("lua-autocomma", { clear = true }),
        callback = function()
                local node = vim.treesitter.get_node ()
                if node and node:type () == "table_constructor" then
                        local line = vim.api.nvim_get_current_line ()
                        if line:find "^%s*[^,%s%-]$" then vim.api.nvim_set_current_line (line..",") end
                end
        end }

---- KEYMAPS -------------------------------------------------------------------------------------------------------------------------
bkmq { "+", T (plusPlusMinusMinus) "+", desc = "USER: i++  i = i + 1", mode = "i" }
bkmq { "-", T (plusPlusMinusMinus) "-", desc = "USER: i--  i = i - 1", mode = "i" }
bkmq { "<leader>ym", function()
        local abs_path = vim.api.nvim_buf_get_name (0)
        local rel_path = abs_path:sub (#(vim.uv.cwd ()) + 2)
        local module   = rel_path:gsub ("%.lua$", ""):gsub ("^lua/", ""):gsub ("/", "."):gsub ("%.init$", "")
        local reg      = ("require(%q)"):format (module)
        vim.fn.setreg ("+", reg)
        vim.notify (reg, nil, { title = "Copied", ft = "lua" })
end, desc = "USER: Module (require)" }
