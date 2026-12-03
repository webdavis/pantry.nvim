local rows = require("pantry.rows")

local M = {}

local markers = { "<<<<<<<", "|||||||", "=======", ">>>>>>>" }

M.target = function(lines, from, direction, count)
  local found = {}
  for row, line in ipairs(lines) do
    for _, marker in ipairs(markers) do
      if line:sub(1, #marker) == marker then
        found[#found + 1] = row
        break
      end
    end
  end
  return rows.step(found, from, direction, count)
end

return M
