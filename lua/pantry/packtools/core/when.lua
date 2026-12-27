local validate = require("pantry.validate")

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
  return type(value) == "string" or validate.argv(value)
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
  if value.pattern == "" or (type(value.pattern) == "table" and vim.tbl_contains(value.pattern, "")) then
    return "late", "has an empty pattern"
  end
  return { event = copy(value.event), pattern = copy(value.pattern) }
end

M.read = function(value)
  if value == nil or value == "late" or value == "startup" or value == "used" then
    return value or "late"
  end
  if type(value) == "table" then
    return event_of(value)
  end
  return "late", "must be startup, late, used or an event description"
end

return M
