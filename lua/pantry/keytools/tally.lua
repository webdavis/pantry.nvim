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

  tally.listed = function(records, options)
    local listed = vim.tbl_map(function(record)
      local used = tally.of(record, options)
      local written = table.concat(record.keys)
      return { mode = record.mode, keys = written, desc = record.desc, group = used.group, uses = used.uses }
    end, records)
    table.sort(listed, function(a, b)
      return a.mode .. " " .. a.keys < b.mode .. " " .. b.keys
    end)
    return listed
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
