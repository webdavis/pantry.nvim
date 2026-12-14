local M = {}

M.resolve = function(opts)
  vim.validate("pantry.packtools", opts, "table", true)
  for name, value in pairs(opts or {}) do
    vim.validate("pantry.packtools." .. tostring(name), value, "nil", "nothing, as packtools has no such option")
  end
  return opts or {}
end

return M
