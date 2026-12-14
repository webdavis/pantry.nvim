local usage = require("pantry.keytools.usage")

local M = {}

M.key = function(record)
  return record.mode .. " " .. table.concat(record.keys)
end

M.new = function(ports)
  local saved, fresh = nil, {}
  local tally = {}

  tally.add = function(record)
    usage.add(fresh, M.key(record), ports.today())
  end

  tally.of = function(record, options)
    saved = saved or ports.read()
    local key = M.key(record)
    return usage.of(usage.merged({ [key] = saved[key] }, { [key] = fresh[key] })[key], ports.today(), options)
  end

  tally.save = function()
    if next(fresh) then
      ports.write(fresh)
      saved = saved and usage.merged(saved, fresh)
      fresh = {}
    end
  end

  return tally
end

return M
