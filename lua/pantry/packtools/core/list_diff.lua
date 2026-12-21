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
  local before, after, rows = by_name(running), by_name(saved), {}
  for name in vim.spairs(vim.tbl_extend("force", {}, before, after)) do
    if not before[name] then
      rows[#rows + 1] = { plugin = name, change = "added" }
    elseif not after[name] then
      rows[#rows + 1] = { plugin = name, change = "removed" }
    else
      for field in vim.spairs(vim.tbl_extend("force", {}, before[name], after[name])) do
        if field ~= "name" and not vim.deep_equal(before[name][field], after[name][field]) then
          rows[#rows + 1] = { plugin = name, field = field, from = before[name][field], to = after[name][field] }
        end
      end
    end
  end
  return rows
end

return M
