local M = {}

local key_of = function(written)
  local mode = written.mode or "n"
  return {
    lhs = written[1],
    rhs = written[2],
    mode = type(mode) == "string" and { mode } or mode,
    desc = written.desc,
    silent = written.silent,
    nowait = written.nowait,
    expr = written.expr,
  }
end

M.read = function(value)
  if value == nil then
    return nil, {}
  end
  local keys = {}
  for _, written in ipairs(value) do
    keys[#keys + 1] = key_of(written)
  end
  return keys, {}
end

return M
