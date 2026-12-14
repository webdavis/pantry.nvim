local modules = require("pantry.packtools.core.modules")

local M = {}

M.new = function(ports, entries)
  local wakeup = {}
  local owners = modules.new(ports.exists)

  wakeup.find = function(name)
    local asleep = {}
    for _, entry in ipairs(entries) do
      if entry.wake ~= false and not ports.loader.loaded(entry) then
        asleep[#asleep + 1] = entry
      end
    end
    local entry = owners.owner(asleep, name)
    if not entry then
      return false
    end
    ports.loader.load(entry, "wake")
    return true
  end

  return wakeup
end

return M
