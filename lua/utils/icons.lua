local function isLoaded(iconProvider)
        local loaded, _ = pcall (require, iconProvider)
        return loaded
end

---@alias IconResult { [1]: string, [2]: string }
---@param provider "real-icons"|"nvim-web-devicons"
---@return fun(type: string): fun(category?: "file"|"directory"|"extension"|"filetype"): any
local function makeIcon(provider)
        return function(type)
                return function(category)
                        local mod = isLoaded (provider) and require (provider) or nil
                        return mod and case (provider) {
                                ["real-icons"]        = function(_)
                                        local i = mod.segment (category, type)
                                        return { i.text, i.hl }
                                end,
                                ["nvim-web-devicons"] = function(_)
                                        local i = mod.get_icon_color ("*."..type, type)
                                        return { i.icon, i.colors }
                                end,
                        } or nil
                end
        end
end

---@param bufnr integer
---@param row integer
---@param col integer
---@param icon string
local function renderIcon(bufnr, row, col, icon)
        local mod = isLoaded "real-icons" and require "real-icons" or nil
        return mod and mod.render (bufnr, row, col, icon) or nil
end

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
return {
        makeIcon   = makeIcon,
        renderIcon = renderIcon,
}
