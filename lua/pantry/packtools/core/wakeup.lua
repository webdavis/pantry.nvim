local modules = require("pantry.packtools.core.modules")

local M = {}

M.new = function(ports, entries)
  local wakeup = {}
  local named = {}
  for _, entry in ipairs(entries) do
    named[entry.name] = entry
  end

  local index

  wakeup.find = function(name)
    index = index or modules.index(ports.listing())
    local entry = named[modules.owner(index, name)]
    if not entry or entry.wake == false then
      return false
    end
    ports.loader.load(entry, "wake")
    return true
  end

  return wakeup
end

return M
