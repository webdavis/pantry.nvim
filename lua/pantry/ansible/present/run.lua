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
  if run.result == "stopped" or run.result == "lost" then
    return run.result
  end
  return ("%s · exit %d"):format(run.result, run.exit)
end

return M
