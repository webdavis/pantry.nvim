local M = {}

M.new = function(pack, notice)
  local adapter = {}

  adapter.add = function(entries)
    local specs = {}
    for _, entry in ipairs(entries) do
      if entry.src then
        specs[#specs + 1] = { name = entry.name, src = entry.src, version = entry.version }
      end
    end
    pack.add(specs, { load = false, confirm = false })
  end

  return adapter
end

return M
