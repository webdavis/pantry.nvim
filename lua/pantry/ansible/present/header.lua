local text = require("pantry.ansible.present.text")
local words = require("pantry.ansible.present.run")

local M = {}

local NARROW = 44

local state = function(run)
  if run.result then
    return words.outcome(run)
  elseif run.stopping then
    return "stopping"
  elseif run.waiting then
    return "input needed"
  end
  return ""
end

local progress = function(run)
  if run.waiting then
    return "Waiting for a password"
  end
  return "Starting"
end

M.lines = function(run, now, width)
  local narrow = width < NARROW
  local indent, gap = narrow and " " or "  ", narrow and " " or "  "
  local left = indent .. table.concat({ "#" .. run.id, run.name, words.mode(run), words.elapsed(run, now) }, gap)
  return {
    text.spread(left, state(run), width),
    text.clip(indent .. progress(run), width),
    "",
  }
end

M.legend = function(width)
  if width < NARROW then
    return " i type  ^\\^N normal  x stop  q hide"
  end
  return "  i type   Ctrl-\\ Ctrl-n leave input   x stop   r rerun   q hide"
end
return M
