local M = {}

M.age = function(time, now)
  return time and time <= now and now - time or nil
end

local MINUTE, HOUR, DAY = 60, 3600, 86400

local SHORT = {
  { 365 * DAY, "y" },
  { 30 * DAY, "mo" },
  { 7 * DAY, "w" },
  { DAY, "d" },
  { HOUR, "h" },
  { MINUTE, "m" },
}

M.short = function(seconds)
  for _, unit in ipairs(SHORT) do
    if seconds >= unit[1] then
      return math.floor(seconds / unit[1]) .. unit[2]
    end
  end
  return "now"
end

local LONG = {
  { 365 * DAY, "last year", "%d years ago" },
  { 30 * DAY, "last month", "%d months ago" },
  { 7 * DAY, "last week", "%d weeks ago" },
  { DAY, "yesterday", "%d days ago" },
  { HOUR, "1 hour ago", "%d hours ago" },
  { MINUTE, "1 min ago", "%d min ago" },
}

M.long = function(seconds)
  for _, unit in ipairs(LONG) do
    local count = math.floor(seconds / unit[1])
    if count >= 1 then
      return count == 1 and unit[2] or unit[3]:format(count)
    end
  end
  return "just now"
end

return M
