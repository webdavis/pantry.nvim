local M = {}

M.split = function(written)
  local keys = {}
  local at = 1
  while at <= #written do
    local name = written:match("^<%a[%w-]*>", at)
    local key = name or written:sub(at, at)
    keys[#keys + 1] = key
    at = at + #key
  end
  return keys
end

return M
