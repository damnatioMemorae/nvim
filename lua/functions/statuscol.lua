function vim.g.renderStatusCol()
        local cnt  = vim.fn.foldclosedend (vim.v.lnum) - vim.v.lnum + 1
        local num  = vim.v.relnum > 0 and vim.v.relnum or vim.v.lnum
        local line = vim.fn.getline (vim.v.lnum)
        if vim.v.virtnum ~= 0 then return "%=" end
        if vim.fn.foldclosed (vim.v.lnum) == vim.v.lnum then
                if line:match "^%S" then
                        local hl   = "#FoldText#"
                        local text = tostring (cnt)
                        return "%"..hl.."%="..text.."%"..hl.." "
                end
        end
        local text = tostring (num)
        return "%="..text.." "
end

--------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------------
vim.o.statuscolumn = "%s%{%v:lua.vim.g.renderStatusCol()%}"
vim.o.signcolumn   = "yes:1"
