local M = {}

local DAY = 86400

M.at = function(history, now)
  local recent, quarter = 0, 0
  for _, time in ipairs(history.times) do
    local age = now - time
    if age <= 30 * DAY then
      recent = recent + 1
    end
    if age <= 90 * DAY then
      quarter = quarter + 1
    end
  end
  return {
    last_change = { age = now - history.times[1], author = history.author },
    recent = recent,
    quarter = quarter,
  }
end

return M
