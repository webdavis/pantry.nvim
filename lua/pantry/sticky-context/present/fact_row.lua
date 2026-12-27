local wording = require("pantry.sticky-context.present.wording")

local M = {}

local WORD = "PantryStickyContextFactWord"

-- The facts of the row, from the most useful to the least.
local ORDER = {
  "callers",
  "callees",
  "uncommitted",
  "test_result",
  "size",
  "coverage",
  "notes",
  "references",
  "implementations",
  "family",
  "breakpoints",
  "search_matches",
  "item",
  "keys",
  "path",
  "words",
  "tasks",
  "neighbours",
  "last_change",
  "commits",
  "doc",
}

local RANK = {}
for index, name in ipairs(ORDER) do
  RANK[name] = index
end

M.split = function(chosen)
  local beside, row = {}, {}
  for _, fact in ipairs(chosen) do
    if fact.trouble and fact.name ~= "test_result" then
      beside[#beside + 1] = fact
    elseif RANK[fact.name] then
      row[#row + 1] = fact
    end
  end
  local rank = function(fact)
    return fact.trouble and 0 or RANK[fact.name]
  end
  table.sort(row, function(a, b)
    return rank(a) < rank(b)
  end)
  return { beside = beside, row = row }
end

-- The facts whose name lists shorten, the least useful first when two lists are as long.
local LISTS = { "callees", "callers" }

local names_in = function(fact)
  if fact.name == "callers" then
    return #(fact.value.names or {})
  end
  return fact.name == "callees" and #fact.value or 0
end

local build = function(name, facts, options, limits)
  local parts = name and { { name .. ": ", "PantryStickyContextFactName" } } or {}
  for index, fact in ipairs(facts) do
    if index > 1 then
      parts[#parts + 1] = { " · ", WORD }
    end
    for _, part in ipairs(wording.parts(fact, { icons = options.icons, names = limits[fact.name] })) do
      parts[#parts + 1] = part
    end
  end
  return parts
end

M.columns = function(parts, width_of)
  local columns = 0
  for _, part in ipairs(parts) do
    columns = columns + width_of(part[1])
  end
  return columns
end

-- Takes one name off the list that shows the most, and says whether there was one to take.
local shorten = function(facts, limits)
  local longest, most = nil, 1
  for _, list in ipairs(LISTS) do
    for _, fact in ipairs(facts) do
      local shown = fact.name == list and (limits[list] or names_in(fact)) or 0
      if shown > most then
        longest, most = list, shown
      end
    end
  end
  if longest then
    limits[longest] = most - 1
  end
  return longest ~= nil
end

-- Gives the parts of the row that fit in `columns`, or nothing when no fact fits.
-- It keeps as many facts as it can, each with as many names as fit, and adds the doc comment only
-- when there is room for it beside all the others.
M.fit = function(name, facts, columns, options)
  local doc, rest = nil, {}
  for _, fact in ipairs(facts) do
    if fact.name == "doc" then
      doc = fact
    else
      rest[#rest + 1] = fact
    end
  end
  local try = function(kept, limits)
    local parts = build(name, kept, options, limits)
    return M.columns(parts, options.width_of) <= columns and parts or nil
  end
  for count = #rest, 1, -1 do
    local kept, limits = { unpack(rest, 1, count) }, {}
    local parts = try(kept, limits)
    while not parts and shorten(kept, limits) do
      parts = try(kept, limits)
    end
    if parts then
      if doc and count == #rest then
        kept[#kept + 1] = doc
        return try(kept, limits) or parts
      end
      return parts
    end
  end
  return doc and #rest == 0 and try({ doc }, {}) or nil
end

return M
