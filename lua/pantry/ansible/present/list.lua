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

local heading = function(runs, width)
  local active = #vim.tbl_filter(function(run)
    return run.result == nil
  end, runs)
  local count = active > 0 and ("%d going · %d done"):format(active, #runs - active) or ("%d done"):format(#runs)
  return text.row({ { " Runs", style.HEADING } }, { { count .. " ", style.DIM } }, width)
end

-- The list of runs: a heading, a blank line, then two lines a run, the shown run marked at the left edge.
M.lines = function(runs, width, now, shown)
  local lines = { heading(runs, width), {} }
  for _, run in ipairs(runs) do
    local mark = run == shown and { "▌", style.HEADING } or { " " }
    local mode = run.mode == "check" and { { "dry run ", style.DIM } } or {}
    lines[#lines + 1] = text.row({ mark, { ("#%d %s"):format(run.id, run.name) } }, mode, width)
    lines[#lines + 1] = text.row(
      { mark, { "  " }, where(run) },
      { { words.elapsed(run, now) .. " ", style.DIM } },
      width
    )
  end
  return lines
end

M.run_at = function(line)
  return line > M.HEAD and math.floor((line - M.HEAD - 1) / ROWS) + 1 or nil
end

M.line_of = function(index)
  return M.HEAD + ROWS * (index - 1) + 1
end

return M
