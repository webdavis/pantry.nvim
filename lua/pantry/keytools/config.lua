local M = {}

local defaults = { modes = { "n", "x", "o" } }

M.resolve = function(opts)
  return vim.tbl_deep_extend("force", defaults, opts or {})
end

return M
