local source = require("pantry.packtools.core.source")

local M = {}

M.plan = function(written)
  local origin, wrong = source.read(written)
  if wrong then
    return { problem = { plugin = written, field = "src", message = wrong } }
  end
  return origin
end

return M
