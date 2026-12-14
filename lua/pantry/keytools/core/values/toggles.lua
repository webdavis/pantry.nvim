local M = {}

M.new = function(written, typed)
  written = written or {}
  local seen, by_typed = {}, {}

  return function(keys, row)
    for name in pairs(written) do
      if not seen[name] then
        seen[name], by_typed[typed(name)] = true, name
      end
    end
    local state = written[by_typed[table.concat(keys) .. row.key]]
    local read, on = pcall(state or error)
    return state and read and (on and "on" or "off") or nil
  end
end

return M
