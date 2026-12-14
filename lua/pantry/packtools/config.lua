local M = {}

M.resolve = function(opts)
  vim.validate("pantry.packtools", opts, "table", true)
  return opts or {}
end

return M
