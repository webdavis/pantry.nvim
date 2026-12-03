local cache = require("pantry.search.cache")

local M = {}

local cover = function(rows, top, bottom)
  local first, last
  for _, row in pairs(rows) do
    if row >= top and row <= bottom then
      first, last = math.min(first or row, row), math.max(last or row, row)
    end
  end
  return first and { first, last + 1 }
end

M.rows = function(old, new, opts)
  if not (old and new) then
    local shown = old or new
    return shown and { shown.top, shown.bottom + 1 }
  end
  local rows = {}
  local moved = old.current ~= new.current
  local hinted = opts.hints ~= false and (moved or old.before ~= new.before)
  if hinted or not rawequal(old.matches, new.matches) then
    return { new.top, new.bottom + 1 }
  end
  if moved then
    table.insert(rows, old.row)
    table.insert(rows, new.row)
  end
  if opts.badge ~= false and (moved or old.top ~= new.top) then
    vim.list_extend(rows, { old.top, new.top })
  end
  return cover(rows, new.top, new.bottom)
end

local shown = cache.win()

local snapshot = function(win, seen)
  if not seen then
    return nil
  end
  local current = seen.matches[seen.place.current]
  return {
    matches = seen.matches,
    current = seen.place.current,
    before = seen.place.before,
    row = current and current.row,
    top = vim.fn.line("w0", win) - 1,
    bottom = vim.fn.line("w$", win) - 1,
  }
end

M.check = function(win, seen, opts, request)
  local now = snapshot(win, seen)
  local range = M.rows(shown[win], now, opts)
  shown[win] = now
  if range then
    request({ win = win, range = range })
  end
end

return M
