local path = require("pantry.sticky-context.present.path")

local M = {}

local counted = function(count, singular, plural)
  return ("%d %s"):format(count, count == 1 and singular or plural)
end

local joined = function(...)
  local kept = {}
  for index = 1, select("#", ...) do
    local part = select(index, ...)
    if part then
      kept[#kept + 1] = part
    end
  end
  return table.concat(kept, " · ")
end

local AGE_UNITS = {
  { 31536000, "y" },
  { 2592000, "mo" },
  { 86400, "d" },
  { 3600, "h" },
  { 60, "m" },
}

local age_of = function(seconds)
  for _, unit in ipairs(AGE_UNITS) do
    if seconds >= unit[1] then
      return math.floor(seconds / unit[1]) .. unit[2]
    end
  end
  return "<1m"
end

local TEST_LABELS = { failed = "test failed", passed = "test passed", stale = "test failed (stale)" }

local WORDS = {
  problems = function(value)
    return joined(
      value.errors > 0 and counted(value.errors, "error", "errors") or nil,
      value.warnings > 0 and counted(value.warnings, "warning", "warnings") or nil
    )
  end,
  test_result = function(value)
    return TEST_LABELS[value]
  end,
  notes = function(value)
    return joined(
      value.todo > 0 and ("%d TODO"):format(value.todo) or nil,
      value.fixme > 0 and ("%d FIXME"):format(value.fixme) or nil
    )
  end,
  uncommitted = function(value)
    return ("+%d −%d uncommitted"):format(value.added, value.removed)
  end,
  last_change = function(value)
    return age_of(value.age) .. " ago · " .. value.author
  end,
  commits = function(value)
    local quarter = counted(value.quarter, "commit/90d", "commits/90d")
    return joined(quarter, value.recent and ("%d in 30d"):format(value.recent))
  end,
  nesting = function(value)
    return ("nesting %d"):format(value)
  end,
  complexity = function(value)
    return ("complexity %d"):format(value)
  end,
  exits = function(value)
    return counted(value, "exit point", "exit points")
  end,
  coverage = function(value)
    if value.covered == 0 then
      if value.retained then
        return "the last full test run did not reach it"
      end
      return "the last test run did not reach it"
    end
    if value.partial then
      return ("the last test run reached %d of %d %s"):format(value.covered, value.total, value.unit or "lines")
    end
    return ("%d%% covered"):format(math.floor(value.covered * 100 / value.total))
  end,
  arguments = function(value)
    local labels = {}
    for index, argument in ipairs(value) do
      labels[index] = "$" .. argument.position .. (argument.label and " " .. argument.label or "")
    end
    return table.concat(labels, " · ")
  end,
  doc = function(value)
    return value
  end,
  return_type = function(value)
    return "returns " .. value
  end,
  callers = function(value)
    local count = counted(value.count, "caller", "callers")
    if value.approximate then
      return "~" .. count
    end
    return count .. " in " .. counted(value.files, "file", "files")
  end,
  references = function(value)
    return counted(value, "reference", "references")
  end,
  callees = function(value)
    local names = table.concat(value, ", ", 1, math.min(2, #value))
    return "calls " .. names .. (#value > 2 and (" +%d"):format(#value - 2) or "")
  end,
  implementations = function(value)
    return counted(value, "implementation", "implementations")
  end,
  family = function(value)
    if value.kind == "implements" then
      return "implements " .. value.owner
    end
    return "overrides " .. value.owner .. (value.separator or ".") .. value.method
  end,
  size = function(value)
    return counted(value, "line", "lines")
  end,
  neighbours = function(value)
    local above = value.above and "↑ " .. value.above
    local below = value.below and "↓ " .. value.below
    return above and below and above .. " " .. below or above or below
  end,
  breakpoints = function(value)
    return counted(value, "breakpoint", "breakpoints")
  end,
  search_matches = function(value)
    return ("%d of %s"):format(value.inside, counted(value.total, "match", "matches"))
  end,
  item = function(value)
    return ("item %d of %d"):format(value.index, value.count)
  end,
  keys = function(value)
    return counted(value, "key", "keys")
  end,
  path = path.jq,
  words = function(value)
    return counted(value, "word", "words")
  end,
  tasks = function(value)
    return ("%d of %d tasks"):format(value.done, value.total)
  end,
}

M.of = function(fact)
  return WORDS[fact.name](fact.value)
end

return M
