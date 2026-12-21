local M = {}

local pad = function(text, width)
  return text .. (" "):rep(math.max(0, width - #text))
end

local counted = function(count, word)
  return ("%d %s%s"):format(count, word, count == 1 and "" or "s")
end

local holds_of = function(list)
  local holds = {}
  for _, plugin in ipairs(list) do
    holds[plugin.name] = plugin.hold
  end
  return holds
end

local part_of = function(row, holds, skipped)
  if holds[row.plugin] then
    return "held"
  elseif skipped[row.plugin] then
    return "skipped"
  elseif row.message then
    return "no commits shown"
  end
  return row.breaking and "breaking" or "updates"
end

local PARTS = {
  { "breaking", "err", 1 },
  { "updates", "info", 1 },
  { "held", "warn", 0.78 },
  { "skipped", "grey", 0.35 },
  { "no commits shown", "grey", 0.35 },
}

local row_of = function(found, colour, alpha, held)
  local detail = found.message or counted(found.commits, "commit")
  local breaking = found.breaking_commits and ("  breaking: " .. found.breaking_commits[1].subject) or ""
  local note = held and ("  held " .. held) or breaking
  return {
    name = found.plugin,
    held = held,
    chunks = { { pad(found.plugin, 24), "text", alpha }, { detail, "grey", alpha }, { note, colour, alpha } },
  }
end

M.rows = function(pending, list, skipped)
  if not pending then
    return { { section = "fetching", alpha = 0.35 } }
  end
  local holds, rows = holds_of(list), {}
  for _, part in ipairs(PARTS) do
    local mine = vim.tbl_filter(function(row)
      return part_of(row, holds, skipped) == part[1]
    end, pending)
    if #mine > 0 then
      if #rows > 0 then
        rows[#rows + 1] = { chunks = {} }
      end
      rows[#rows + 1] = { section = part[1], alpha = part[3] }
      for _, row in ipairs(mine) do
        rows[#rows + 1] = row_of(row, part[2], part[3], holds[row.plugin])
      end
    end
  end
  return #rows > 0 and rows or { { section = "every plugin is up to date", alpha = 0.35 } }
end

M.apply_all = function(pending, list, skipped)
  local holds, names = holds_of(list), {}
  for _, row in ipairs(pending or {}) do
    local part = part_of(row, holds, skipped)
    if part == "breaking" or part == "updates" then
      names[#names + 1] = row.plugin
    end
  end
  return names
end

M.header = function(pending, list, skipped)
  if not pending then
    return "fetching the new commits…"
  end
  local holds, count = holds_of(list), {}
  for _, row in ipairs(pending) do
    local part = part_of(row, holds, skipped)
    count[part] = (count[part] or 0) + 1
  end
  local updates = (count.breaking or 0) + (count.updates or 0)
  local text = counted(updates, "update") .. ", " .. (count.breaking or 0) .. " breaking"
  text = count.held and (text .. "  ·  " .. count.held .. " held") or text
  return count.skipped and (text .. "  ·  " .. count.skipped .. " skipped") or text
end

M.legend = { { "u", "update" }, { "s", "skip" }, { "U", "apply all" }, { "]v", "views" }, { "q", "close" } }

return M
