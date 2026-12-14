local M = {}

local outcome_of = function(result)
  if (result.signal or 0) ~= 0 then
    return false, ("stopped by signal %d"):format(result.signal)
  end
  return result.code == 0, result.output
end

M.new = function(ports)
  local builds = {}
  local rows, by_name = {}, {}

  builds.watch = function(entries)
    by_name = {}
    for _, entry in ipairs(entries) do
      by_name[entry.name] = entry.build and entry or nil
    end
    return next(by_name) ~= nil
  end

  builds.start = function(entry, path)
    local row = { plugin = entry.name, state = "running", output = "" }
    rows[#rows + 1] = row
    ports.later(function()
      if type(entry.build) == "function" then
        ports.load(entry)
      end
      ports.progress({ plugin = entry.name, field = "build", message = "started" })
      ports.run(entry.build, { name = entry.name, path = path }, function(result)
        local ok, output = outcome_of(result)
        row.state, row.output = ok and "done" or "failed", output
        if ok then
          ports.progress({ plugin = entry.name, field = "build", message = "done" })
          ports.succeeded(entry.name, path)
        else
          ports.notice({ plugin = entry.name, field = "build", message = "failed: " .. output })
        end
      end)
    end)
    return row
  end

  builds.changed = function(change)
    local entry = by_name[change.name]
    if entry and change.kind ~= "delete" then
      builds.start(entry, change.path)
    end
  end

  builds.rows = function()
    return rows
  end

  builds.busy = function()
    for _, row in ipairs(rows) do
      if row.state == "running" then
        return true
      end
    end
    return false
  end

  return builds
end

return M
