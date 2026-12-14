local sequence = require("pantry.keytools.sequence")

local M = {}

local longest_in = function(lookup)
  local longest = 1
  for _, records in pairs(lookup) do
    for written in pairs(records) do
      longest = math.max(longest, #sequence.split(written))
    end
  end
  return longest
end

local written = function(typed, from, to)
  local keys = {}
  for at = from, to do
    keys[#keys + 1] = typed[at].key
  end
  return table.concat(keys)
end

M.of = function(typed, lookup)
  local longest, entries, at = longest_in(lookup), {}, 1
  while at <= #typed do
    local mode = typed[at].mode
    local records = lookup[mode] or {}
    local to = math.min(#typed, at + longest - 1)
    while to > at and not records[written(typed, at, to)] do
      to = to - 1
    end
    local keys = written(typed, at, to)
    local record = records[keys]
    table.insert(entries, 1, {
      mode = mode,
      keys = keys,
      desc = record and record.desc,
      owner = record and record.owner,
      matched = record ~= nil,
    })
    at = to + 1
  end
  return entries
end

return M
