local M = {}

local copy = function(value)
  if type(value) ~= "table" then
    return value
  end
  local copied = {}
  for at, item in ipairs(value) do
    copied[at] = item
  end
  return copied
end

M.read = function(value)
  if value == "startup" then
    return "startup"
  end
  if type(value) == "table" then
    return { event = copy(value.event), pattern = copy(value.pattern) }
  end
  if value == nil or value == "late" then
    return "late"
  end
  return "late", "must be startup, late or an event description"
end

return M
