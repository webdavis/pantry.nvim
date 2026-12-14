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

local LEGEND = {
  output = { "i type", "^\\^N normal", "%s runs", "x stop", "r rerun", "q hide" },
  list = { "j/k pick", "%s output", "x stop", "r rerun", "q hide" },
}
local DROPPED_FIRST = { ["r rerun"] = 1, ["x stop"] = 2 }

M.legend = function(width, pane, wide)
  local narrow = width < NARROW
  local indent = narrow and " " or "  "
  local items = vim.tbl_map(function(item)
    return item:format(wide and "tab" or "l")
  end, LEGEND[pane])
  for drop = 1, 2 do
    local line = indent .. table.concat(items, "  ")
    if text.width(line) <= width then
      return line
    end
    items = vim.tbl_filter(function(item)
      return DROPPED_FIRST[item] ~= drop
    end, items)
  end
  return text.clip(indent .. table.concat(items, "  "), width)
end
return M
