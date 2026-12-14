local M = {}

M.read = function(written)
  local src = written:find(":") and written or "https://github.com/" .. written
  return { src = src, name = written:match("([^/]+)/*$"):gsub("%.git$", "") }
end

return M
