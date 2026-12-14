local M = {}

M.new = function(ports)
  local loader = {}
  local loaded = {}

  loader.load = function(entry, why)
    if loaded[entry.name] then
      return
    end
    loaded[entry.name] = true
    local at = ports.clock()
    ports.packadd(entry)
    if entry.setup then
      entry.setup()
    end
    ports.records.add({ plugin = entry.name, at = at, took = ports.clock() - at, why = why })
  end

  return loader
end

return M
