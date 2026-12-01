local fn   = vim.fn
local fs   = vim.fs
local iter = vim.iter

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

hlq "MiniHipatterns"
{ "Fixme", "@comment.error" }
    { "Hack", "@comment.warning" }
    { "Todo", "@comment.todo" }
    { "Hint", "@comment.hint" }
    { "Note", "@comment.note" }
    { "Code", "@comment.code" }
    { "Url", "@comment.url" }

local dirs = fs.dir (fn.stdpath "config".."/lua/core/")
local function words()
        return iter (dirs)
            :fold ({}, function(acc, k, v)
                    acc["colors."..k] = v
                    return acc
            end)
end

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
return {
        "nvim-mini/mini.hipatterns",
        version = false,
        event   = "BufReadPost",
        opts    = function(_, opts)
                local hi          = require "mini.hipatterns"
                opts.highlighters = opts.highlighters or {}
                local function _notInTsCapture(capture, groupFn)
                        return function(buf, match, data)
                                local caps = vim.treesitter.get_captures (buf, data.line - 1, data.from_col - 1)
                                for _, c in ipairs (caps) do
                                        if c.capture == capture then
                                                return groupFn (buf, match, data)
                                        end
                                end
                                return nil
                        end
                end
                local function getHighlight(cb)
                        return function(_, match) return hi.compute_hex_color_group (cb (match), "bg") end
                end
                local function getHexLong(match)
                        return match
                end
                local function wordColorGroup(_, match)
                        local hex = words ()[match]
                        if hex == nil then return nil end
                        return hi.compute_hex_color_group (hex, "bg")
                end
                local function inComment(buf, row, col)
                        local ok, captures = pcall (vim.treesitter.get_captures, buf, row, col)
                        if not ok then return false end
                        for _, cap in ipairs (captures or {}) do
                                if cap.capture:match "comment" then return true end
                        end
                        return false
                end
                local function hlComKeyword(hl)
                        return function(_words)
                                local keywords = iter (_words)
                                    :fold ({}, function(acc, word)
                                            acc[word] = true
                                            return acc
                                    end)
                                return {
                                        pattern = "()%u+:()",
                                        group   = function(buf, match, data)
                                                return inComment (buf, data.line - 1, data.from_col)
                                                    and keywords[match:sub (1, -2)]
                                                    and (hl or "Todo")
                                        end,
                                }
                        end
                end
                local highlighters = {
                        code       = {
                                pattern = "`[^`]+`",
                                group   = function(buf, _match, data)
                                        if not inComment (buf, data.line, data.from_col) then return nil end
                                        return "MiniHipatternsCode"
                                end,
                        },
                        fixme      = hlComKeyword "MiniHipatternsFixme" { "FIXME", "BUG", "ERROR" },
                        hack       = hlComKeyword "MiniHipatternsHack" { "HACK", "WARNING", "WARN", "FIX" },
                        todo       = hlComKeyword "MiniHipatternsTodo" { "TODO", "WIP" },
                        hint       = hlComKeyword "MiniHipatternsHint" { "HINT", "DONE" },
                        note       = hlComKeyword "MiniHipatternsNote" { "NOTE", "XXX", "INFO", "DOCS", "PERF", "TEST" },
                        -- url        = { pattern = "https?://%S+", group = "MiniHipatternsUrl" },
                        hex_color  = { pattern = "#%x%x%x%x%x%x%f[%X]", group = getHighlight (getHexLong) },
                        word_color = { pattern = "%f[%w]()%S+()%f[%W]", group = wordColorGroup },
                }
                opts.highlighters  = vim.tbl_extend ("keep", opts.highlighters or {}, highlighters)
        end,
}
