local cache = require("pantry.search.cache")

local M = {}

local scans = cache.buf()

local smartcase_applies = function(pattern)
  return vim.o.ignorecase and vim.o.smartcase and pattern:gsub("\\.", ""):find("%u") ~= nil
end

local find = function(buf, pattern)
  local found = {}
  local ok, raw = pcall(vim.fn.matchbufline, buf, pattern, 1, "$")
  for _, match in ipairs(ok and raw or {}) do
    table.insert(found, { row = match.lnum - 1, col = match.byteidx, end_col = match.byteidx + #match.text })
  end
  return found
end

local total_in_neovim = function(buf)
  local ok, count = pcall(vim.api.nvim_buf_call, buf, function()
    return vim.fn.searchcount({ maxcount = 0, timeout = 0 })
  end)
  return ok and count.total
end

local neovim_counts_another = function(buf, pattern, total)
  local counted = pattern == vim.fn.getreg("/") and total_in_neovim(buf)
  return counted and counted ~= total
end

M.scan = function(buf, pattern)
  if not smartcase_applies(pattern) then
    return find(buf, pattern)
  end
  local found = find(buf, "\\C" .. pattern)
  -- Neovim drops 'smartcase' for a pattern that * or # made, and only its own count of the last pattern shows that.
  if neovim_counts_another(buf, pattern, #found) then
    return find(buf, "\\c" .. pattern)
  end
  return found
end

M.get = function(buf, pattern)
  local cached = scans[buf]
  local tick = vim.api.nvim_buf_get_changedtick(buf)
  if not cached or cached.pattern ~= pattern or cached.tick ~= tick then
    cached = { pattern = pattern, tick = tick, found = M.scan(buf, pattern) }
    scans[buf] = cached
  end
  return cached.found
end

return M
