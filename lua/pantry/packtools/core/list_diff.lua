local source = require("pantry.packtools.core.source")

local M = {}

local name_of = function(plugin)
  local origin = type(plugin.src) == "string" and source.read(plugin.src)
  return plugin.name or (origin and origin.name)
end

local by_name = function(list)
  local named = {}
  for _, plugin in ipairs(list) do
    named[name_of(plugin)] = plugin
  end
  return named
end

M.diff = function(running, saved)
  local before, rows = by_name(running), {}
  for name in vim.spairs(by_name(saved)) do
    if not before[name] then
      rows[#rows + 1] = { plugin = name, change = "added" }
    end
  end
  return rows
end

return M
