local M = {}

local holds = function(root, path)
  return path:sub(1, #root + 1) == root .. "/"
end

M.name = function(source, roots)
  local found, longest = nil, 0
  for _, root in ipairs(roots.plugins) do
    if #root > longest and holds(root, source) then
      found, longest = root:match("[^/]+$"), #root
    end
  end
  return found
end

return M
