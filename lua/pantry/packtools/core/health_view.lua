local M = {}

local pad = function(text, width)
  return text .. (" "):rep(math.max(0, width - #text))
end

local counted = function(count, word)
  return ("%d %s%s"):format(count, word, count == 1 and "" or "s")
end

local row_of = function(found, colour, alpha)
  return {
    name = found.plugin,
    icon = { colour == "err" and "err" or "info", colour, alpha },
    chunks = { { pad(found.plugin or "", 24), "text", alpha }, { found.message or "", colour, alpha } },
  }
end

M.rows = function(found)
  local rows = {}
  for _, part in ipairs({ { "problems", "err", 1, false }, { "notes", "info", 0.78, true } }) do
    local mine = vim.tbl_filter(function(row)
      return (row.info == true) == part[4]
    end, found)
    if #mine > 0 then
      if #rows > 0 then
        rows[#rows + 1] = { chunks = {} }
      end
      rows[#rows + 1] = { section = part[1], alpha = part[3] }
      for _, row in ipairs(mine) do
        rows[#rows + 1] = row_of(row, part[2], part[3])
      end
    end
  end
  if #rows == 0 then
    rows = { { section = "fine", alpha = 0.35 }, { chunks = { { "every check passed", "ok", 0.35 } } } }
  end
  return rows
end

M.header = function(found)
  local notes = #vim.tbl_filter(function(row)
    return row.info == true
  end, found)
  return counted(#found - notes, "problem") .. "  ·  " .. counted(notes, "note")
end

M.legend = { { "gf", "setup" }, { "r", "run again" }, { "]v", "views" }, { "q", "close" } }

return M
