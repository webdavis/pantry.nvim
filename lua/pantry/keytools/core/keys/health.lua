local M = {}

local summary = function(count)
  if count == 0 then
    return "no findings"
  end
  return count == 1 and "1 finding" or ("%d findings"):format(count)
end

M.write = function(health, checks, findings)
  if not findings then
    return health.ok("keytools is set up and off")
  end
  health.ok("keytools is on")
  local found = {}
  for _, check in ipairs(checks) do
    found[check] = 0
  end
  for _, finding in ipairs(findings) do
    found[finding.check] = found[finding.check] + 1
  end
  for _, check in ipairs(checks) do
    health[found[check] == 0 and "ok" or "warn"](check .. ": " .. summary(found[check]))
  end
end

return M
