local source = require("pantry.packtools.core.source")

local M = {}

M.name_of = function(plugin)
  if type(plugin) ~= "table" then
    return nil
  end
  if plugin.name then
    return plugin.name
  end
  local origin = type(plugin.src) == "string" and source.read(plugin.src)
  return origin and origin.name or (type(plugin.dir) == "string" and plugin.dir:match("([^/]+)/*$"))
end

M.apply = function(plugins, chosen, exists)
  local applied, problems = {}, {}
  for at, plugin in ipairs(plugins) do
    local name = M.name_of(plugin)
    local dir = name and chosen[name]
    if dir and exists(dir) then
      plugin = vim.deepcopy(plugin)
      plugin.src, plugin.version, plugin.hold = nil, nil, nil
      plugin.dir, plugin.name = dir, name
    elseif dir then
      local message = dir .. " does not exist, so the installed copy loads"
      problems[#problems + 1] = { plugin = name, field = "local", message = message }
    end
    applied[at] = plugin
  end
  return applied, problems
end

return M
