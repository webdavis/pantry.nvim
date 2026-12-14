local claims = require("pantry.packtools.core.claims")
local entry = require("pantry.packtools.core.entry")

local M = {}

local keyed = function(written, last)
  local keys = {}
  for key in pairs(written) do
    if type(key) ~= "number" or key < 1 or key > last or key % 1 ~= 0 then
      keys[#keys + 1] = key
    end
  end
  table.sort(keys, function(a, b)
    return tostring(a) < tostring(b)
  end)
  return keys
end

local add = function(checked, item, place)
  local normal, found = entry.check(item, place)
  if normal and checked.named[normal.name] then
    found[#found + 1] = { plugin = normal.name, field = "name", message = "is listed twice; the first entry is kept" }
  elseif normal then
    checked.named[normal.name] = true
    checked.entries[#checked.entries + 1] = normal
  end
  for _, problem in ipairs(found) do
    checked.problems[#checked.problems + 1] = problem
  end
  return normal
end

M.check = function(written)
  if type(written) ~= "table" then
    return {}, { { message = "the plugin list must be a table" } }
  end
  local checked = { entries = {}, problems = {}, named = {} }
  local last = table.maxn(written)
  for place = 1, last do
    if written[place] ~= nil then
      add(checked, written[place], place)
    end
  end
  for _, key in ipairs(keyed(written, last)) do
    local normal = add(checked, written[key], tostring(key))
    local message = "sits under the key " .. tostring(key) .. "; list it without a key"
    checked.problems[#checked.problems + 1] = { plugin = normal and normal.name or tostring(key), message = message }
  end
  vim.list_extend(checked.problems, claims.settle(checked.entries))
  return checked.entries, checked.problems
end

return M
