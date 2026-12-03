local M = {}

local ERROR, WARN = 1, 2

M.count = function(diagnostics, block)
  local found = { errors = 0, warnings = 0 }
  for _, diagnostic in ipairs(diagnostics) do
    local line = diagnostic.lnum + 1
    if line >= block.line and line <= block.last then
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
