vim.o.comments      = "://,f:/*,e:*/"
vim.o.commentstring = "// %s"
vim.o.suffixesadd   = ".odin"

vim.cmd "compiler odin"
local function getOdinroot()
        if vim.fn.executable "odin" == 0 then
                vim.notify ("Couldn't find odin executable in PATH", vim.log.levels.ERROR)
                return nil
        end
        local ps = vim.system ({ "odin", "root" }, { text = true }):wait ()
        if ps.code ~= 0 or ps.stdout == nil or ps.stdout == "" then
                vim.notify ("Failed to retrieve ODINROOT with error: "..ps.stderr, vim.log.levels.ERROR)
                return nil
        end
        return ps.stdout:gsub ("\n", "")
end

if vim.b.odin_root == nil then vim.b.odin_root = getOdinroot () end
if vim.b.odin_root ~= nil then
        vim.opt.path:append (vim.b.odin_root.."base")
        vim.opt.path:append (vim.b.odin_root.."core")
        vim.opt.path:append (vim.b.odin_root.."vendor")
        vim.opt.path:append (vim.b.odin_root.."shared")
end
