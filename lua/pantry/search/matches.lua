local M = {}

local smartcase_applies = function(pattern, ignorecase, smartcase)
  return ignorecase and smartcase and pattern:gsub("\\.", ""):find("%u") ~= nil
end

local scan = function(probe, buf, pattern, use_smartcase)
  if not use_smartcase then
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
  local native_search = 0
  local find = function(buf, pattern)
    local cached = scans[buf]
    local tick = probe.tick(buf)
    local ignorecase, smartcase = probe.case()
    if
      not cached
      or cached.pattern ~= pattern
      or cached.tick ~= tick
      or cached.ignorecase ~= ignorecase
      or cached.smartcase ~= smartcase
      or (cached.native_search and cached.native_search ~= native_search)
    then
      local use_smartcase = smartcase_applies(pattern, ignorecase, smartcase)
      cached = {
        pattern = pattern,
        tick = tick,
        ignorecase = ignorecase,
        smartcase = smartcase,
        native_search = use_smartcase and native_search or nil,
        found = scan(probe, buf, pattern, use_smartcase),
      }
      scans[buf] = cached
    end
    return scope(buf, cached.found)
  end

  local invalidate_native = function()
    native_search = native_search + 1
  end

  return find, invalidate_native
end

return M
