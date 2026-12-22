local results = require("pantry.ansible.results.core.results")
local style = require("pantry.ansible.present.style")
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

-- The badge as chunks, each count in the colour of its outcome.
local chunks = function(entry, check, short)
  local found = {}
  for _, status in ipairs(results.ORDER) do
    local count = entry.counts[status]
    if count then
      local word = short and MARKS[status] .. count
        or ("%s %d"):format((check and CHECK_WORDS or WORDS)[status] or status, count)
      if #found > 0 then
        found[#found + 1] = { short and " " or " · ", style.DIM }
      end
      found[#found + 1] = { word, style.status(status) }
    end
  end
  local time = M.time(entry.slowest)
  if time then
    found[#found + 1] = { (short and " " or "  ") .. time, style.DIM }
  end
  return found
end

M.wide = function(entry, check)
  return text.plain(chunks(entry, check, false))
end

M.compact = function(entry)
  return text.plain(chunks(entry, false, true))
end

M.fit = function(entry, check, room)
  for _, short in ipairs({ false, true }) do
    local found = chunks(entry, check, short)
    if text.width(text.plain(found)) <= room then
      return found
    end
  end
end

return M
