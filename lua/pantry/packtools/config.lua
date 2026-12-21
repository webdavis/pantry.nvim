local M = {}

local known =
  { enabled = "boolean", plugins = "table", setup_dir = "string", setup_ignore = "table", wait_days = "number" }

M.resolve = function(opts)
  vim.validate("pantry.packtools", opts, "table", true)
  for name, value in pairs(opts or {}) do
    vim.validate(
      "pantry.packtools." .. tostring(name),
      value,
      known[name] or "nil",
      known[name] == nil and "nothing, as packtools has no such option" or nil
    )
  end
  return opts or {}
end

return M
