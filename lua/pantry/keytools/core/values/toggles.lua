local M = {}

M.new = function(written, typed)
  local states = {}
  for keys, state in pairs(written or {}) do
    states[typed(keys)] = state
  end

  return function(keys, row)
    local state = states[table.concat(keys) .. row.key]
    local read, on = pcall(state or error)
    return state and read and (on and "on" or "off") or nil
  end
end

return M
