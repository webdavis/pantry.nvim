local source = require("pantry.packtools.core.source")

local M = {}

local name_of = function(plugin)
  local origin = type(plugin.src) == "string" and source.read(plugin.src)
  local folder = type(plugin.dir) == "string" and plugin.dir:match("([^/]+)/*$")
  return plugin.name or (origin and origin.name) or folder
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
        local from, to = before[name][field], after[name][field]
        local compared = field ~= "name" and type(from) ~= "function" and type(to) ~= "function"
        if compared and not vim.deep_equal(from, to) then
          rows[#rows + 1] = { plugin = name, field = field, from = from, to = to }
        end
      end
    end
  end
  return rows
end

return M
