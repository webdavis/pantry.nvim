local M = {}

local smartcase_applies = function(pattern, ignorecase, smartcase)
  return ignorecase and smartcase and pattern:gsub("\\.", ""):find("%u") ~= nil
end

local scan = function(probe, buf, pattern, ignorecase, smartcase)
  if not smartcase_applies(pattern, ignorecase, smartcase) then
    return probe.find(buf, pattern)
  end
  local found = probe.find(buf, "\\C" .. pattern)
  -- Neovim drops 'smartcase' for a pattern that * or # made, and only its own count of the last pattern shows that.
  local native = probe.native_total(buf, pattern)
  if native and native ~= #found then
    return probe.find(buf, "\\c" .. pattern)
  end
  return found
end

M.new = function(scans, probe, scope)
  return function(buf, pattern)
    local cached = scans[buf]
    local tick = probe.tick(buf)
    local ignorecase, smartcase = probe.case()
    if
      not cached
      or cached.pattern ~= pattern
      or cached.tick ~= tick
      or cached.ignorecase ~= ignorecase
      or cached.smartcase ~= smartcase
    then
      cached = {
        pattern = pattern,
        tick = tick,
        ignorecase = ignorecase,
        smartcase = smartcase,
        found = scan(probe, buf, pattern, ignorecase, smartcase),
      }
      scans[buf] = cached
    end
    return scope(buf, cached.found)
  end
end

return M
