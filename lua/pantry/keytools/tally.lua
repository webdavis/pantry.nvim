local usage = require("pantry.keytools.usage")

local M = {}

M.key = function(record)
  return record.mode .. " " .. table.concat(record.keys)
end

M.new = function(ports)
  local fresh = {}
  local tally = {}

  tally.add = function(record)
    usage.add(fresh, M.key(record), ports.today())
  end

  tally.save = function()
    if next(fresh) then
      ports.write(fresh)
      fresh = {}
    end
  end

  return tally
end

return M
