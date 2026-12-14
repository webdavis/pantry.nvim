local M = {}

M.clock = function(seconds)
  seconds = math.max(0, math.floor(seconds))
  local hours, minutes = math.floor(seconds / 3600), math.floor(seconds / 60) % 60
  if hours > 0 then
    return ("%d:%02d:%02d"):format(hours, minutes, seconds % 60)
  end
  return ("%02d:%02d"):format(minutes, seconds % 60)
end

M.elapsed = function(run, now)
  return M.clock(run.duration or (now - run.started))
end

M.mode = function(run)
  return run.mode == "check" and "dry run" or "run"
end

M.title = function(run)
  local title = ("#%d %s"):format(run.id, run.name)
  return run.mode == "check" and title .. " dry run" or title
end

M.outcome = function(run)
  if run.result == "stopped" or run.result == "lost" or run.exit == nil then
    return run.result
  end
  return ("%s · exit %d"):format(run.result, run.exit)
end

M.step = function(state, task)
  if not task.number then
    return nil
  elseif state.plan and task.number <= state.plan then
    return ("%d/%d"):format(task.number, state.plan)
  end
  return ("task %d"):format(task.number)
end

M.task = function(state, task, gap)
  local step = M.step(state, task)
  return step and step .. gap .. task.name or task.name
end

M.summary = function(summary)
  local parts = {}
  for _, name in ipairs({ "ok", "failed", "unreachable" }) do
    if summary[name] > 0 then
      parts[#parts + 1] = ("%d %s"):format(summary[name], name)
    end
  end
  return table.concat(parts, "  ")
end

M.ended = function(run)
  local summary = run.state and run.state.summary
  if summary and run.result ~= "stopped" then
    return run.result .. "  " .. M.summary(summary)
  end
  return M.outcome(run)
end

return M
