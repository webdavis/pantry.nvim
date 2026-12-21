local M = {}

local pad = function(text, width)
  return text .. (" "):rep(math.max(2, width - #text))
end

local counted = function(count, word)
  return ("%d %s%s"):format(count, word, count == 1 and "" or "s")
end

local WARNINGS = { lock = true, src = true, list = true }

local PARTS = {
  { "errors", "err", 1, "err", "error" },
  { "warnings", "warn", 0.78, "warn", "warning" },
  { "notes", "info", 0.55, "info", "note" },
}

local part_of = function(found)
  return found.info and "notes" or (WARNINGS[found.field] and "warnings" or "errors")
end

local row_of = function(found, part)
  return {
    name = found.plugin,
    icon = { part[4], part[2], part[3] },
    chunks = {
      { pad(found.plugin or "", 24), "text", part[3], part[3] == 1 and "b" or nil },
      { found.message or "", "grey", part[3] },
    },
  }
end

M.rows = function(found)
  local rows = {}
  for _, part in ipairs(PARTS) do
    local mine = vim.tbl_filter(function(row)
      return part_of(row) == part[1]
    end, found)
    if #mine > 0 then
      if #rows > 0 then
        rows[#rows + 1] = { chunks = {} }
      end
      rows[#rows + 1] = { section = part[1], alpha = part[3] }
      for _, row in ipairs(mine) do
        rows[#rows + 1] = row_of(row, part)
      end
    end
  end
  if #rows == 0 then
    rows = { { section = "fine", alpha = 0.35 }, { chunks = { { "every check passed", "ok", 0.35 } } } }
  end
  return rows
end

M.header = function(found, version)
  local parts = { "Neovim " .. version }
  for _, part in ipairs(PARTS) do
    parts[#parts + 1] = counted(#vim.tbl_filter(function(row)
      return part_of(row) == part[1]
    end, found), part[5])
  end
  return table.concat(parts, "  ·  ")
end

M.legend = { { "gf", "setup" }, { "r", "run again" }, { "]v", "views" }, { "q", "close" } }

return M
