local usage = require("pantry.keytools.core.usage.usage")

local M = {}

M.key = function(record)
  return record.mode .. " " .. table.concat(record.keys)
end

M.new = function(ports, days_kept)
  local saved, fresh = nil, {}
  local tally = {}

  tally.add = function(record)
    usage.add(fresh, M.key(record), ports.today())
  end

  tally.of = function(records, options)
    saved = saved or ports.read()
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

  tally.listed = function(records, options)
    local listed = vim.tbl_map(function(record)
      local used = tally.of({ record }, options)
      local written = table.concat(record.keys)
      return { mode = record.mode, keys = written, desc = record.desc, group = used.group, uses = used.uses }
    end, records)
    table.sort(listed, function(a, b)
      return a.mode .. " " .. a.keys < b.mode .. " " .. b.keys
    end)
    return listed
  end

  tally.save = function()
    if next(fresh) and ports.write(usage.trimmed(usage.merged(ports.read(), fresh), ports.today(), days_kept)) then
      saved = saved and usage.merged(saved, fresh)
      fresh = {}
    end
  end

  return tally
end

return M
