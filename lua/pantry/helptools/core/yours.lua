local settings = require("pantry.helptools.core.settings")

return function(rows, current)
  local now = {}
  for _, row in ipairs(settings(current)) do
    now[row.path] = row.default
  end
  return vim.tbl_map(function(row)
    local value = now[row.path]
    if value ~= nil and not vim.deep_equal(value, row.default) then
      return vim.tbl_extend("force", row, { yours = value })
    end
    return row
  end, rows)
end
