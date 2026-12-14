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

  loader.load = function(entry, why)
    if loaded[entry.name] then
      return
    end
    loaded[entry.name] = true
    local at = ports.clock()
    if not step(entry, "files", ports.packadd) then
      loaded[entry.name] = nil
      return
    end
    if entry.setup then
      step(entry, "setup", entry.setup)
    end
    ports.records.add({ plugin = entry.name, at = at, took = ports.clock() - at, why = why })
  end

  return loader
end

return M
