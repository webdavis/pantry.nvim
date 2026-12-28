local spans_lines = require("pantry.search.multiline")

local M = {}

local smartcase_applies = function(pattern, ignorecase, smartcase)
  return ignorecase and smartcase and pattern:gsub("\\.", ""):find("%u") ~= nil
end

local with_flags = function(regex, prefix, flags)
  return regex:sub(1, prefix) .. flags .. regex:sub(prefix + 1)
end

local scan = function(probe, buf, pattern, regex, prefix, use_smartcase, spent)
  if not use_smartcase then
    return probe.find(buf, regex, spent)
  end
  local found = probe.find(buf, with_flags(regex, prefix, "\\C"), spent)
  -- Neovim drops 'smartcase' for a pattern that * or # made, and only its own count of the last pattern shows that.
  local native = probe.native_total(buf, pattern)
  if native and not found.scanned and native ~= #found then
    return probe.find(buf, with_flags(regex, prefix, "\\c"), spent)
  end
  return found
end

M.new = function(scans, probe, scope, dialect, start)
  local native_search = 0
  local last_pattern, last_magic, last_engine, last_literals, find

  local for_pattern = function(pattern, magic, engine, literals)
    local multiline, regex, prefix = spans_lines(pattern, magic, engine, literals)
    if multiline then
      return nil
    end
    if not magic then
      regex = with_flags(regex, prefix, "\\M")
    end

    return function(buf, whole)
      local cached = scans[buf]
      local tick = probe.tick(buf)
      local ignorecase, smartcase = probe.case()
      if
        not cached
        or cached.pattern ~= pattern
        or cached.regex ~= regex
        or cached.engine ~= engine
        or (cached.tick ~= tick and not probe.inserting())
        or cached.ignorecase ~= ignorecase
        or cached.smartcase ~= smartcase
        or (cached.native_search and cached.native_search ~= native_search)
        or (whole and (cached.found.scanned or cached.found.skipped))
      then
        local use_smartcase = smartcase_applies(pattern, ignorecase, smartcase)
        cached = {
          pattern = pattern,
          regex = regex,
          engine = engine,
          tick = tick,
          lines = vim.api.nvim_buf_line_count(buf),
          ignorecase = ignorecase,
          smartcase = smartcase,
          native_search = use_smartcase and native_search or nil,
          found = scan(probe, buf, pattern, regex, prefix, use_smartcase, not whole and start() or nil),
        }
        scans[buf] = cached
      end
      return scope(buf, cached.found, whole), cached.lines
    end
  end

  local prepare = function(pattern, typing)
    local magic, engine, literals = dialect(pattern, typing)
    if pattern ~= last_pattern or magic ~= last_magic or engine ~= last_engine or literals ~= last_literals then
      last_pattern, last_magic, last_engine, last_literals = pattern, magic, engine, literals
      find = for_pattern(pattern, magic, engine, literals)
    end
    return find
  end

  local invalidate_native = function()
    native_search = native_search + 1
  end

  return prepare, invalidate_native
end

return M
