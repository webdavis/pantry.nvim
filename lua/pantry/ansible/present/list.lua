local events = require("pantry.ansible.core.events")
local style = require("pantry.ansible.present.style")
local text = require("pantry.ansible.present.text")
local words = require("pantry.ansible.present.run")

local M = {}

M.HEAD = 2
local ROWS = 2

local where = function(run)
  if run.result then
    return { run.result, style.result(run.result) }
  elseif run.stopping then
    return { "stopping", style.CHANGED }
  elseif run.waiting then
    return { "password", style.CHANGED }
  end
  local task = run.state and events.task(run.state)
  local step = task and words.step(run.state, task)
  if task or run.terminal_only then
    return { step and "running " .. step or "running", style.RUNNING }
  end
  return { "starting", style.RUNNING }
end

M.lines = function(runs, width, now, shown, focused)
  local lines = { {}, {} }
  local position = 0
  for index, run in ipairs(runs) do
    if run == shown then
      position = index
    end
    local mode = run.mode == "check" and { { "dry run ", style.DIM } } or {}
    lines[#lines + 1] = text.row({
      style.marker(run == shown),
      { ("#%d "):format(run.id), style.DIM },
      { run.name, run == shown and style.HEADING or nil },
    }, mode, width)
    lines[#lines + 1] = text.row({ { "   " }, where(run) }, { { words.elapsed(run, now) .. " ", style.DIM } }, width)
  end
  local count = ("%d/%d "):format(position, #runs)
  lines[1] = text.row({ { " Runs", focused and style.HEADING or style.DIM } }, { { count, style.DIM } }, width)
  return lines
end

M.run_at = function(line)
  return line > M.HEAD and math.floor((line - M.HEAD - 1) / ROWS) + 1 or nil
end

M.line_of = function(index)
  return M.HEAD + ROWS * (index - 1) + 1
end

return M
