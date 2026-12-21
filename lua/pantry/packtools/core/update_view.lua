local M = {}

local pad = function(text, width)
  return text .. (" "):rep(math.max(2, width - #text))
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
  if row.failed then
    return "could not check"
  elseif holds[row.plugin] then
    return "held"
  elseif skipped[row.plugin] then
    return "skipped"
  elseif row.message then
    return "no commits shown"
  end
  return row.breaking and "breaking" or "updates"
end

local PARTS = {
  { "breaking", "err", 1, "bolt" },
  { "updates", "info", 1, "up" },
  { "could not check", "err", 1, "err" },
  { "held", "warn", 0.78, "lock" },
  { "skipped", "grey", 0.35, "dot" },
  { "no commits shown", "grey", 0.35, "dot" },
}

local SHOWN = 3

local commit_rows = function(rows, found, alpha, held)
  local log = found.log or {}
  for i = 1, math.min(#log, SHOWN) do
    local subject = log[i].subject
    local colour = (subject:match("^%a+!:") or subject:match("^%a+%b()!:")) and "err" or "grey"
    rows[#rows + 1] = {
      name = found.plugin,
      held = held,
      updatable = true,
      chunks = { { "   > " .. log[i].rev:sub(1, 7) .. " │ ", "faint", alpha }, { subject, colour, alpha } },
    }
  end
  if #log > SHOWN then
    rows[#rows + 1] = {
      name = found.plugin,
      held = held,
      updatable = true,
      chunks = { { ("     … %d more"):format(#log - SHOWN), "faint", alpha } },
    }
  end
end

local row_of = function(found, part, held)
  local alpha = part[3]
  local note = held and ("held " .. held) or (found.breaking and "breaking" or nil)
  return {
    name = found.plugin,
    held = held,
    updatable = found.commits ~= nil or nil,
    icon = { part[4], part[2], alpha },
    chunks = {
      { pad(found.plugin, 24), "text", alpha, alpha == 1 and "b" or nil },
      { found.message or counted(found.commits, "commit"), "grey", alpha },
    },
    note = note and { note, part[2], alpha },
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
        rows[#rows + 1] = row_of(row, part, holds[row.plugin])
        commit_rows(rows, row, part[3], holds[row.plugin])
      end
    end
  end
  local seen = {}
  for _, row in ipairs(pending) do
    seen[row.plugin] = true
  end
  local current = vim.tbl_filter(function(plugin)
    return not seen[plugin.name] and plugin.state ~= "missing"
  end, list)
  if #current > 0 then
    rows[#rows + 1] = #rows > 0 and { chunks = {} } or nil
    rows[#rows + 1] = { section = "up to date", alpha = 0.35 }
    for _, plugin in ipairs(current) do
      rows[#rows + 1] = { name = plugin.name, icon = { "ok", "ok", 0.35 }, chunks = { { plugin.name, "text", 0.35 } } }
    end
  end
  return #rows > 0 and rows or { { section = "nothing to update", alpha = 0.35 } }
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

M.header = function(pending, list, skipped, progress)
  if not pending then
    return progress and ("fetching %d of %d plugins…"):format(progress.done, progress.total)
      or "fetching the new commits…"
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
