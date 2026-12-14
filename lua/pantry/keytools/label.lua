local M = {}

local symbols = { space = "␣", cr = "↵", tab = "⇥", bs = "⌫", esc = "⎋" }

M.new = function()
  return function(key)
    local name = key:match("^<(.+)>$")
    return name and symbols[name:lower()] or key
  end
end

return M
