local M = {}

local first_day = function(today, days)
  local year, month, day = today:match("^(%d+)-(%d+)-(%d+)$")
  return os.date("%Y-%m-%d", os.time({ year = year, month = month, day = day - days + 1, hour = 12 }))
end

M.uses = function(days_counted, today, days)
  local from, uses = first_day(today, days), 0
  for day, count in pairs(days_counted or {}) do
    if day >= from then
      uses = uses + count
    end
  end
  return uses
end

M.of = function(days_counted, today, options)
  local uses = M.uses(days_counted, today, options.days)
  local group = uses == 0 and "never" or uses < options.rarely and "rarely" or "most"
  return { group = group, uses = uses }
end

M.add = function(counts, key, day)
  counts[key] = counts[key] or {}
  counts[key][day] = (counts[key][day] or 0) + 1
end

M.trimmed = function(counts, today, days)
  local from, kept = first_day(today, days), {}
  for key, days_counted in pairs(counts) do
    for day, count in pairs(days_counted) do
      if day >= from then
        kept[key] = kept[key] or {}
        kept[key][day] = count
      end
    end
  end
  return kept
end

M.merged = function(one, two)
  local all = {}
  for _, counts in ipairs({ one, two }) do
    for key, days_counted in pairs(counts) do
      all[key] = all[key] or {}
      for day, count in pairs(days_counted) do
        all[key][day] = (all[key][day] or 0) + count
      end
    end
  end
  return all
end

return M
