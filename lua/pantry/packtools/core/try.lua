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

M.stale = function(tried)
  local gone = {}
  for name, plugin in vim.spairs(tried) do
    if not plugin.kept then
      gone[#gone + 1] = name
    end
  end
  return gone
end

return M
