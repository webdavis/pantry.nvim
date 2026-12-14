local events = require("pantry.ansible.core.events")
local text = require("pantry.ansible.present.text")
local words = require("pantry.ansible.present.run")

local M = {}

local NARROW = 44
local COUNTS = { "running", "ok", "changed", "failed", "skipped", "unreachable" }
local SHOWN_AT_ZERO = { running = true, ok = true, changed = true, failed = true, skipped = true }

local state = function(run, narrow)
  if run.result then
    return words.outcome(run)
  elseif run.stopping then
    return "stopping"
  elseif run.waiting then
    return "input needed"
  end
  return not narrow and run.state and run.state.play or ""
end

local progress = function(run, gap)
  local task = run.state and events.task(run.state)
  if run.waiting then
    return "Waiting for a password"
  elseif task then
    return words.task(run.state, task, gap)
  elseif run.terminal_only then
    return "Terminal only"
  end
  return "Starting"
end

local listed = function(counts, names, narrow)
  local parts = {}
  for _, name in ipairs(names) do
    if counts[name] > 0 or (SHOWN_AT_ZERO[name] and not narrow) then
      parts[#parts + 1] = ("%d %s"):format(counts[name], name)
    end
  end
  return parts
end

local hosts = function(run, narrow)
  local live = run.state
  if not live or not live.callback then
    return {}
  elseif run.result then
    return { live.summary and words.summary(live.summary) or "no recap" }
  end
  local failed = #events.failed_hosts(live)
  local flag = failed > 0 and { ("!%d failed"):format(failed) } or {}
  return vim.list_extend(flag, listed(events.counts(live), COUNTS, narrow))
end

M.lines = function(run, now, width)
  local narrow = width < NARROW
  local indent, gap = narrow and " " or "  ", narrow and " " or "  "
  local left = indent .. table.concat({ "#" .. run.id, run.name, words.mode(run), words.elapsed(run, now) }, gap)
  local counts = hosts(run, narrow)
  return {
    text.spread(left, state(run, narrow), width),
    text.clip(indent .. progress(run, gap), width),
    #counts > 0 and text.clip(indent .. table.concat(counts, "  "), width) or "",
  }
end

M.legend = function(width)
  if width < NARROW then
    return " i type  ^\\^N normal  x stop  q hide"
  end
  return "  i type   Ctrl-\\ Ctrl-n leave input   x stop   r rerun   q hide"
end

return M
