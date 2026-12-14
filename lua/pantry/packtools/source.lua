local M = {}

M.read = function(written)
  return { src = "https://github.com/" .. written, name = written:match("[^/]+$") }
end

return M
