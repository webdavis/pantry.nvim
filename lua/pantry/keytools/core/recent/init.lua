local keys = require("pantry.keytools.core.keys")

local M = {}

local longest_in = function(lookup)
  local longest = 1
  for _, records in pairs(lookup) do
    for written in pairs(records) do
      longest = math.max(longest, #keys.split(written))
    end
  end
  return longest
end

local written = function(typed, from, to)
  local pressed = {}
  for at = from, to do
    pressed[#pressed + 1] = typed[at].key
  end
  return table.concat(pressed)
end

local modes = { v = "x", V = "x", ["\22"] = "x", s = "s", S = "s", ["\19"] = "s", i = "i", R = "i", c = "c", t = "t" }

local mode_of = function(mode)
  return mode:sub(1, 2) == "no" and "o" or modes[mode:sub(1, 1)] or "n"
end

M.of = function(typed, lookup)
  local longest, entries, at = longest_in(lookup), {}, 1
  while at <= #typed do
    local mode = mode_of(typed[at].mode)
    local records = lookup[mode] or {}
    local to = math.min(#typed, at + longest - 1)
    while to > at and not records[written(typed, at, to)] do
      to = to - 1
    end
    local sequence = written(typed, at, to)
    local record = records[sequence]
    table.insert(entries, 1, {
      mode = mode,
      keys = sequence,
      desc = record and record.desc,
      owner = record and record.owner,
      matched = record ~= nil,
    })
    at = to + 1
  end
  return entries
end

M.lookup = function(records)
  local lookup = {}
  for _, record in ipairs(records) do
    lookup[table.concat(record.keys)] = record
  end
  return lookup
end

local LOOKED_UP = { "n", "x", "o", "i" }

M.entries = function(typed, records, buffer)
  local lookup = {}
  for _, mode in ipairs(LOOKED_UP) do
    lookup[mode] = M.lookup(keys.table(records(mode)).records(mode, buffer))
  end
  return M.of(typed, lookup)
end

return M
