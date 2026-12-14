local M = {}

M.new = function(ports)
  local loader = {}

  loader.load = function(entry, why)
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
