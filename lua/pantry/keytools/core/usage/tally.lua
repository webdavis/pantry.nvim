local usage = require("pantry.keytools.core.usage.usage")

local M = {}

M.key = function(record)
  return record.mode .. " " .. table.concat(record.keys)
end

M.new = function(ports, options)
  local file = options.file or ports.state .. "/pantry/keytools/usage.json"
  local saved, fresh = nil, {}
  local tally = {}

  tally.add = function(record)
    usage.add(fresh, M.key(record), ports.today())
  end

  tally.of = function(records)
    saved = saved or ports.read(file)
    local days = {}
    for _, record in ipairs(records) do
      local key = M.key(record)
      for _, counts in ipairs({ saved, fresh }) do
        for day, count in pairs(counts[key] or {}) do
          days[day] = (days[day] or 0) + count
        end
      end
    end
    return usage.of(days, ports.today(), options)
  end

  tally.listed = function(records)
    local listed = vim.tbl_map(function(record)
      local used = tally.of({ record })
      local written = table.concat(record.keys)
      return { mode = record.mode, keys = written, desc = record.desc, group = used.group, uses = used.uses }
    end, records)
    table.sort(listed, function(a, b)
      return a.mode .. " " .. a.keys < b.mode .. " " .. b.keys
    end)
    return listed
  end

  tally.save = function()
    local counts = next(fresh) and usage.trimmed(usage.merged(ports.read(file), fresh), ports.today(), options.days)
    if counts and ports.write(file, counts) then
      saved = saved and usage.merged(saved, fresh)
      fresh = {}
    end
  end

  return tally
end

return M
