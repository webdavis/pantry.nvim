local flatten = require("pantry.helptools.core.settings")

return function(value, settings)
  local known = {}
  for _, row in ipairs(settings or {}) do
    known[row.path] = row
  end
  local rows = {}
  for _, example in ipairs(flatten(value)) do
    local setting = known[example.path] or {}
    local mine = setting.default
    if setting.yours ~= nil then
      mine = setting.yours
    end
    if not (vim.deep_equal(example.default, setting.default) and vim.deep_equal(example.default, mine)) then
      rows[#rows + 1] =
        { path = example.path, example = example.default, default = setting.default, yours = setting.yours }
    end
  end
  return rows
end
