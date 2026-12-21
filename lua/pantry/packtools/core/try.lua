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

M.try = function(ports)
  return function(written)
    local plan = M.plan(written)
    if plan.problem then
      return { plan.problem }
    end
    local path = ports.clone(plan.src, plan.name)
    ports.use_path(path)
    local tried = ports.tried.read()
    tried[plan.name] = { src = plan.src }
    ports.tried.write(tried)
    return { { plugin = plan.name, path = path, message = "loaded for this Neovim only", info = true } }
  end
end

M.keep = function(ports)
  return function(name)
    local tried = ports.tried.read()
    if not tried[name] then
      return { { plugin = name, message = "was not tried" } }
    end
    tried[name].kept = true
    ports.tried.write(tried)
    return { { plugin = name, entry = M.entry(name, tried[name].src) } }
  end
end

return M
