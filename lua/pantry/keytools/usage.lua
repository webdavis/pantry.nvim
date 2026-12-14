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

return M
