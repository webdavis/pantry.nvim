local M = {}

local MONTH_START = { 0, 31, 59, 90, 120, 151, 181, 212, 243, 273, 304, 334, 365 }

local function leap_days(year)
  return math.floor(year / 4) - math.floor(year / 100) + math.floor(year / 400)
end

M.iso = function(text)
  if type(text) ~= "string" then
    return nil
  end
  local date, clock, fraction, zone = text:match("^(%d%d%d%d%-%d%d%-%d%d)T(%d%d:%d%d:%d%d)(%.?%d*)(.*)$")
  if not date then
    return nil
  end
  local offset = 0
  if zone ~= "Z" then
    local sign, hours, minutes = zone:match("^([+-])(%d%d):?(%d%d)$")
    if not sign or tonumber(hours) > 23 or tonumber(minutes) > 59 then
      return nil
    end
    offset = (sign == "-" and -1 or 1) * (hours * 60 + minutes)
  end
  local year, month, day = date:match("^(%d+)%-(%d+)%-(%d+)$")
  year, month, day = tonumber(year), tonumber(month), tonumber(day)
  local hour, minute, second = clock:match("^(%d+):(%d+):(%d+)$")
  hour, minute, second = tonumber(hour), tonumber(minute), tonumber(second)
  local start = MONTH_START[month]
  local leap = leap_days(year) - leap_days(year - 1)
  if
    month < 1
    or month > 12
    or day < 1
    or day > MONTH_START[month + 1] - start + (month == 2 and leap or 0)
    or hour > 23
    or minute > 59
    or second > 60
    or (fraction ~= "" and not fraction:match("^%.%d+$"))
  then
    return nil
  end
  local days = (year - 1970) * 365 + leap_days(year - 1) - leap_days(1969) + start + day - 1
  days = days + (month > 2 and leap or 0)
  return ((days * 24 + hour) * 60 + minute - offset) * 60000 + (second + (tonumber(fraction) or 0)) * 1000
end

return M
