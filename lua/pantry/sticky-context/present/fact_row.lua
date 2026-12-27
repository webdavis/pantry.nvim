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
  table.sort(row, function(a, b)
    return RANK[a.name] < RANK[b.name]
  end)
  return { beside = beside, row = row }
end

local build = function(name, facts, options)
  local parts = name and { { name .. ": ", "PantryStickyContextFactName" } } or {}
  for index, fact in ipairs(facts) do
    if index > 1 then
      parts[#parts + 1] = { " · ", WORD }
    end
    for _, part in ipairs(wording.parts(fact, options)) do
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

-- Gives the parts of the row that fit in `columns`, or nothing when no fact fits.
M.fit = function(name, facts, columns, options)
  local kept = { unpack(facts) }
  while #kept > 0 do
    local parts = build(name, kept, options)
    if M.columns(parts, options.width_of) <= columns then
      return parts
    end
    kept[#kept] = nil
  end
end

return M
