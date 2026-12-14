local M = {}

local holds = function(root, path)
  return path:sub(1, #root + 1) == root .. "/"
end

M.name = function(source, roots)
  for _, root in ipairs(roots.plugins) do
    if holds(root, source) then
      return root:match("[^/]+$")
    end
  end
end

return M
