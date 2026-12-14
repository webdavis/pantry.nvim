local modules = require("pantry.packtools.modules")

local M = {}

M.new = function(ports, entries)
  local wakeup = {}
  local named = {}
  for _, entry in ipairs(entries) do
    named[entry.name] = entry
  end

  wakeup.find = function(name)
    local entry = named[modules.owner(modules.index(ports.listing()), name)]
    if not entry or entry.wake == false then
      return false
    end
    ports.loader.load(entry, "wake")
    return true
  end

  return wakeup
end

return M
