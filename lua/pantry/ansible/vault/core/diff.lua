local M = {}

local SIDE_BY_SIDE = 80

M.split = function(columns)
  return columns >= SIDE_BY_SIDE and "vertical" or "horizontal"
end

M.internal = function(diffopt, diffexpr)
  return diffexpr == "" and vim.tbl_contains(vim.split(diffopt, ",", { plain = true }), "internal")
end

M.names = function(path)
  return { "ansible-vault://HEAD:" .. path, "ansible-vault://" .. path }
end

M.labels = function(path)
  return { "HEAD · " .. path, "working copy · " .. path }
end

return M
