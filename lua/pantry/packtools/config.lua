local M = {}

local daily_or_off = function(value)
  return value == "daily" or value == false
end

local known = {
  check_updates = daily_or_off,
  enabled = "boolean",
  list_file = "string",
  plugins = "table",
  setup_dir = "string",
  setup_ignore = "table",
  wait_days = "number",
}
local expected = { check_updates = '"daily" or false' }

M.resolve = function(opts)
  vim.validate("pantry.packtools", opts, "table", true)
  for name, value in pairs(opts or {}) do
    vim.validate(
      "pantry.packtools." .. tostring(name),
      value,
      known[name] or "nil",
      known[name] == nil and "nothing, as packtools has no such option" or expected[name]
    )
  end
  return opts or {}
end

return M
