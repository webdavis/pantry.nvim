local M = {}

M.new = function()
  return { callback = false, counted = 0, tasks = {}, failed = {} }
end

local fold = {}

fold.play = function(state, event)
  state.play, state.plan, state.counted, state.current = event.name, event.tasks, 0, nil
end

fold.task = function(state, event)
  if event.counted then
    state.counted = state.counted + 1
  end
  state.tasks[event.id] = {
    name = event.name,
    role = event.role,
    path = event.path,
    line = event.line,
    number = event.counted and state.counted or nil,
    hosts = {},
  }
  state.current = event.id
end

fold.running = function(state, event)
  local task = state.tasks[event.task]
  if task then
    task.hosts[event.host] = { status = "running" }
  end
end

fold.result = function(state, event)
  local task = state.tasks[event.task]
  if task then
    task.hosts[event.host] = {
      status = event.status,
      ignored = event.ignored,
      duration = event.duration,
      msg = event.msg,
      diff = event.diff,
      stderr = event.stderr,
    }
  end
  if (event.status == "failed" and not event.ignored) or event.status == "unreachable" then
    state.failed[event.host] = task and task.name or true
  end
end

fold.stats = function(state, event)
  local summary = { ok = 0, failed = 0, unreachable = 0, hosts = {} }
  for host, counts in pairs(event.hosts) do
    local outcome = counts.unreachable > 0 and "unreachable" or counts.failures > 0 and "failed" or "ok"
    summary[outcome] = summary[outcome] + 1
    summary.hosts[host] = outcome
  end
  state.summary = summary
end

M.fold = function(state, event)
  state.callback = true
  local apply = fold[event.event]
  if apply then
    apply(state, event)
  end
  return state
end

M.task = function(state)
  return state.current and state.tasks[state.current]
end

M.counts = function(state)
  local counts = { running = 0, ok = 0, changed = 0, failed = 0, skipped = 0, unreachable = 0 }
  local task = M.task(state)
  for _, host in pairs(task and task.hosts or {}) do
    local status = host.ignored and "ok" or host.status
    counts[status] = counts[status] + 1
  end
  return counts
end

M.failed_hosts = function(state)
  local hosts = vim.tbl_keys(state.failed)
  table.sort(hosts)
  return hosts
end

return M
