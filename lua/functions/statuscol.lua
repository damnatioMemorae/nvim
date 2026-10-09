local o  = vim.o
local v  = vim.v
local fn = vim.fn

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

function _G.renderStatusCol()
        local cnt  = fn.foldclosedend(v.lnum) - v.lnum + 1
        local num  = v.relnum > 0 and v.relnum or v.lnum
        local line = fn.getline(v.lnum)
        if v.virtnum ~= 0 then return "%=" end
        if fn.foldclosed(v.lnum) == v.lnum then
                if line:match "^%S" then
                        local hl   = "#FoldText#"
                        local text = tostring(cnt)
                        return "%" .. hl .. "%=" .. text .. "%" .. hl .. " "
                end
        end
        local text = tostring(num)
        return "%=" .. text .. " "
end

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------

o.statuscolumn = "%s%{%v:lua.renderStatusCol()%}"
o.signcolumn   = "yes:1"
