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

local shown = function(value)
  if value == nil then
    return "none"
  end
  return type(value) == "string" and value or vim.inspect(value, { newline = " ", indent = "" })
end

M.notice = function(rows, file)
  if #rows == 0 then
    return nil
  end
  local parts = vim.tbl_map(function(row)
    if row.change then
      return row.plugin .. " " .. row.change
    end
    return ("%s %s %s → %s"):format(row.plugin, row.field, shown(row.from), shown(row.to))
  end, rows)
  return ("%s changed: %s; restart Neovim to apply"):format(vim.fs.basename(file), table.concat(parts, "; "))
end

local marked
marked = function(value)
  if type(value) == "function" then
    return "<function>"
  end
  if type(value) ~= "table" then
    return value
  end
  local copy = {}
  for key, inner in pairs(value) do
    copy[key] = marked(inner)
  end
  return copy
end

M.readable = function(list)
  local kept = {}
  for index = 1, table.maxn(list) do
    if list[index] then
      local entry = {}
      for field, value in pairs(list[index]) do
        if type(value) ~= "function" then
          entry[field] = field == "version" and type(value) == "table" and tostring(value) or marked(value)
        end
      end
      kept[#kept + 1] = entry
    end
  end
  return kept
end

M.unreadable = function(file, failure)
  return ("could not read %s: %s"):format(vim.fs.basename(file), failure)
end

return M
