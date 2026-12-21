local source = require("pantry.packtools.core.source")

local M = {}

M.plan = function(written)
  local origin, wrong = source.read(written)
  if wrong then
    return { problem = { plugin = written, field = "src", message = wrong } }
  end
  return origin
end

M.entry = function(name, src)
  local named = source.read(src).name == name and "" or (", name = %q"):format(name)
  return ("{ src = %q%s }"):format(src, named)
end

return M
