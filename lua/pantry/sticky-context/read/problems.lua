local lines = require("pantry.sticky-context.core.lines")

local M = {}

local ERROR, WARN = 1, 2

M.count = function(diagnostics, block)
  local found = { errors = 0, warnings = 0 }
  for _, diagnostic in ipairs(diagnostics) do
    if lines.contains(block, diagnostic.lnum + 1) then
      if diagnostic.severity == ERROR then
        found.errors = found.errors + 1
      elseif diagnostic.severity == WARN then
        found.warnings = found.warnings + 1
      end
    end
  end
  return found
end

return M
