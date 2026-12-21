local flatten = require("pantry.helptools.core.settings")

return function(value, settings)
  local known = {}
  for _, row in ipairs(settings or {}) do
    known[row.path] = row
  end
  local rows = {}
  for _, example in ipairs(flatten(value)) do
    local setting = known[example.path] or {}
    if not vim.deep_equal(example.default, setting.default) then
      rows[#rows + 1] = { path = example.path, example = example.default, default = setting.default }
    end
  end
  return rows
end
