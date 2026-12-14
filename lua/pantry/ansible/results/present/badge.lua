local results = require("pantry.ansible.results.core.results")
local text = require("pantry.ansible.present.text")
local words = require("pantry.ansible.present.run")

local M = {}

local WORDS = { changed = "changed" }
local CHECK_WORDS = { changed = "would change" }
local MARKS = { failed = "!", unreachable = "x", ignored = "?", changed = "+", ok = "=", skipped = "-" }

M.time = function(seconds)
  if not seconds then
    return nil
  end
  seconds = math.floor(seconds + 0.5)
  return seconds < 100 and ("%ds"):format(seconds) or words.clock(seconds)
end

local joined = function(parts, gap, time, time_gap)
  local line = table.concat(parts, gap)
  return time and line .. time_gap .. time or line
end

M.wide = function(entry, check)
  local parts = {}
  for _, status in ipairs(results.ORDER) do
    if entry.counts[status] then
      local word = (check and CHECK_WORDS or WORDS)[status] or status
      parts[#parts + 1] = ("%s %d"):format(word, entry.counts[status])
    end
  end
  return joined(parts, " · ", M.time(entry.slowest), "  ")
end

M.compact = function(entry)
  local parts = {}
  for _, status in ipairs(results.ORDER) do
    if entry.counts[status] then
      parts[#parts + 1] = MARKS[status] .. entry.counts[status]
    end
  end
  return joined(parts, " ", M.time(entry.slowest), " ")
end

M.fit = function(entry, check, room)
  for _, line in ipairs({ M.wide(entry, check), M.compact(entry) }) do
    if text.width(line) <= room then
      return line
    end
  end
end

return M
