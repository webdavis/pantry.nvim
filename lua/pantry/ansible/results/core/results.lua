local M = {}

M.ORDER = { "failed", "unreachable", "ignored", "changed", "ok", "skipped" }

M.locate = function(run, path, line)
  if not path or not line then
    return nil
  end
  for _, span in ipairs(run.remap or {}) do
    if span.temp == path and line >= span.from and line < span.from + span.count then
      return span.source, span.line + line - span.from
    end
  end
  if (run.files or {})[path] or path == run.playbook and run.kind == "role" then
    return nil
  end
  return path, line
end

local status_of = function(host)
  return host.status == "failed" and host.ignored and "ignored" or host.status
end

M.collect = function(run)
  local found = {}
  local ids = vim.tbl_keys(run.state and run.state.tasks or {})
  table.sort(ids)
  for _, id in ipairs(ids) do
    local task = run.state.tasks[id]
    local path, line = M.locate(run, task.path, task.line)
    local hosts = vim.tbl_filter(function(name)
      return task.hosts[name].status ~= "running"
    end, vim.tbl_keys(task.hosts))
    if path and #hosts > 0 then
      found[path] = found[path] or {}
      local entry = found[path][line] or { path = path, line = line, counts = {}, results = {}, runs = 0 }
      found[path][line] = entry
      entry.runs = entry.runs + 1
      table.sort(hosts)
      for _, name in ipairs(hosts) do
        local host = task.hosts[name]
        local status = status_of(host)
        entry.counts[status] = (entry.counts[status] or 0) + 1
        if host.duration and (not entry.slowest or host.duration > entry.slowest) then
          entry.slowest = host.duration
        end
        entry.results[#entry.results + 1] = vim.tbl_extend("force", host, {
          host = name,
          status = status,
          task = task.name,
          role = task.role,
        })
      end
    end
  end
  return found
end

M.failures = function(found)
  local items = {}
  local paths = vim.tbl_keys(found)
  table.sort(paths)
  for _, path in ipairs(paths) do
    local lines = vim.tbl_keys(found[path])
    table.sort(lines)
    for _, line in ipairs(lines) do
      for _, result in ipairs(found[path][line].results) do
        if result.status == "failed" or result.status == "unreachable" then
          items[#items + 1] = { path = path, line = line, host = result.host, msg = result.msg }
        end
      end
    end
  end
  return items
end

M.relative = function(root, path)
  return vim.startswith(path, root .. "/") and path:sub(#root + 2) or path
end

M.first = function(results)
  for index, result in ipairs(results) do
    if result.status == "failed" or result.status == "unreachable" then
      return index
    end
  end
  return 1
end

return M
