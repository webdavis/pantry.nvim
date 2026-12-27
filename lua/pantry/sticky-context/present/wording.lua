local path = require("pantry.sticky-context.present.path")

local M = {}

local WORD = "PantryStickyContextFactWord"
local TROUBLE = { warn = "PantryStickyContextFactWarn", error = "PantryStickyContextFactError" }

local ICONS = {
  git = { "\u{e702} ", "git " },
  test = { "\u{f0c3} ", "test " },
  passed = { "\u{f00c}", "✓" },
  failed = { "\u{f00d}", "✗" },
}

local icon = function(name, options)
  return ICONS[name][options.icons and 1 or 2]
end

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

-- Splits a label into its numbers, in the value colour, and the words between them.
local numbers_apart = function(text)
  local parts = {}
  for words, digits in text:gmatch("(%D*)(%d*)") do
    if words ~= "" then
      parts[#parts + 1] = { words, WORD }
    end
    if digits ~= "" then
      parts[#parts + 1] = { digits }
    end
  end
  return parts
end

-- Shows the first `limit` names and counts the rest.
local named = function(word, names, total, limit, group)
  local shown = math.min(#names, limit or #names)
  local parts = { { word .. " ", WORD } }
  for index = 1, shown do
    parts[#parts + 1] = { names[index], group }
    if index < shown then
      parts[#parts + 1] = { ", ", WORD }
    end
  end
  if total > shown then
    parts[#parts + 1] = { (" +%d"):format(total - shown), WORD }
  end
  return parts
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

local TEST_MARKS = { passed = "passed", failed = "failed", stale = "failed" }
local TEST_GROUPS = {
  passed = "PantryStickyContextFactPassed",
  failed = "PantryStickyContextFactFailed",
  stale = "PantryStickyContextFactWarn",
}

local LABELS = {
  problems = function(value)
    return joined(
      value.errors > 0 and counted(value.errors, "error", "errors") or nil,
      value.warnings > 0 and counted(value.warnings, "warning", "warnings") or nil
    )
  end,
  notes = function(value)
    return joined(
      value.todo > 0 and ("%d TODO"):format(value.todo) or nil,
      value.fixme > 0 and ("%d FIXME"):format(value.fixme) or nil
    )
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
  return_type = function(value)
    return "returns " .. value
  end,
  references = function(value)
    return counted(value, "reference", "references")
  end,
  implementations = function(value)
    return counted(value, "implementation", "implementations")
  end,
  size = function(value)
    return counted(value, "line", "lines")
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
  words = function(value)
    return counted(value, "word", "words")
  end,
  tasks = function(value)
    return ("%d of %d tasks"):format(value.done, value.total)
  end,
}

local PARTS = {
  callers = function(value, options)
    if #(value.names or {}) == 0 then
      return numbers_apart(counted(value.count, "caller", "callers"))
    end
    return named("callers", value.names, value.count, options.names, "PantryStickyContextFactCallers")
  end,
  callees = function(value, options)
    return named("calls", value, #value, options.names, "PantryStickyContextFactCalls")
  end,
  uncommitted = function(value, options)
    return {
      { icon("git", options), "PantryStickyContextFactGit" },
      { ("+%d"):format(value.added), "PantryStickyContextFactAdded" },
      { " " },
      { ("−%d"):format(value.removed), "PantryStickyContextFactRemoved" },
    }
  end,
  test_result = function(value, options)
    local parts = {
      { icon("test", options), WORD },
      { icon(TEST_MARKS[value], options), TEST_GROUPS[value] },
    }
    if value == "stale" then
      parts[#parts + 1] = { " stale", WORD }
    end
    return parts
  end,
  doc = function(value)
    return { { value } }
  end,
  neighbours = function(value)
    local parts = {}
    if value.above then
      parts = { { "after ", WORD }, { value.above } }
    end
    if value.below then
      parts[#parts + 1] = { #parts > 0 and ", before " or "before ", WORD }
      parts[#parts + 1] = { value.below }
    end
    return parts
  end,
  path = function(value)
    return { { path.jq(value) } }
  end,
  family = function(value)
    if value.kind == "implements" then
      return { { "implements ", WORD }, { value.owner } }
    end
    return { { "overrides ", WORD }, { value.owner .. (value.separator or ".") .. value.method } }
  end,
}

-- Gives the fact as parts of text, each with the group that colours it or none for the value colour.
M.parts = function(fact, options)
  options = options or {}
  if fact.trouble and fact.name ~= "test_result" then
    return { { LABELS[fact.name](fact.value), TROUBLE[fact.trouble] } }
  end
  local parts = PARTS[fact.name]
  if parts then
    return parts(fact.value, options)
  end
  return numbers_apart(LABELS[fact.name](fact.value))
end

M.of = function(fact, options)
  local text = {}
  for index, part in ipairs(M.parts(fact, options)) do
    text[index] = part[1]
  end
  return table.concat(text)
end

return M
