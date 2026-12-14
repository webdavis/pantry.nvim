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

local are_names = function(value)
  if type(value) == "string" then
    return true
  end
  if type(value) ~= "table" or #value == 0 then
    return false
  end
  for _, item in ipairs(value) do
    if type(item) ~= "string" then
      return false
    end
  end
  return true
end

local event_of = function(value)
  for field in pairs(value) do
    if field ~= "event" and field ~= "pattern" then
      return "late", "has an unknown field " .. tostring(field)
    end
  end
  if not are_names(value.event) then
    return "late", "needs an event name or a list of event names"
  end
  if value.pattern ~= nil and not are_names(value.pattern) then
    return "late", "has a pattern that is not text or a list of text"
  end
  return { event = copy(value.event), pattern = copy(value.pattern) }
end

M.read = function(value)
  if value == nil or value == "late" or value == "startup" then
    return value or "late"
  end
  if type(value) == "table" then
    return event_of(value)
  end
  return "late", "must be startup, late or an event description"
end

return M
