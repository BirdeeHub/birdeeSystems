-- lua-repl plugin
function override:displayresults(result)
    for _, v in ipairs(result) do
        local t = type(v)
        if type((debug.getmetatable(v) or {}).__tostring) == "function" then
            io.stdout:write(tostring(v) .. "\n")
        else
            io.stdout:write((_G.repl_inspect or require('inspect'))(v) .. "\n")
        end
    end
end
