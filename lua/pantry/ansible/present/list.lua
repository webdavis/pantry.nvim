local events = require("pantry.ansible.core.events")
local text = require("pantry.ansible.present.text")
local words = require("pantry.ansible.present.run")

local M = {}

local where = function(run)
  if run.result then
    return run.result
  elseif run.stopping then
    return "stopping"
  elseif run.waiting then
    return "password"
  end
  local task = run.state and events.task(run.state)
  return task and words.step(run.state, task) or (task or run.terminal_only) and "running" or "starting"
end

local row = function(run, width)
  local state = (run.mode == "check" and "check " or "") .. where(run)
  local left = text.clip((" #%d %s"):format(run.id, run.name), width - text.width(state) - 1)
  return text.spread(left, state, width)
end

M.lines = function(runs, width)
  local active = #vim.tbl_filter(function(run)
    return run.result == nil
  end, runs)
  local lines = { (" %d active  %d finished"):format(active, #runs - active) }
  for _, run in ipairs(runs) do
    lines[#lines + 1] = row(run, width)
  end
  return lines
end

return M
