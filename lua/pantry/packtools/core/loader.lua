local M = {}

M.new = function(ports)
  local loader = {}
  local loaded = {}

  local step = function(entry, field, run)
    local ok, wrong = pcall(run, entry)
    if not ok then
      ports.notice({ plugin = entry.name, field = field, message = tostring(wrong) })
    end
    return ok
  end

  loader.load = function(entry, why, trigger)
    if loaded[entry.name] then
      return
    end
    loaded[entry.name] = true
    local at = ports.clock()
    local files = function()
      ports.packadd(entry, trigger, why)
    end
    if not step(entry, "files", files) then
      loaded[entry.name] = nil
      return
    end
    if entry.setup then
      step(entry, "setup", entry.setup)
    end
    ports.records.add({ plugin = entry.name, at = at, took = ports.clock() - at, why = why })
  end

  loader.loaded = function(entry)
    return loaded[entry.name] == true
  end

  return loader
end

return M
