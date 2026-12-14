local lookup = require("pantry.ansible.project.core.lookup")

local M = {}

local warn = function(found, at, kind, name)
  found[#found + 1] = { row = at.row, col = at.col, end_col = at.end_col, kind = kind, name = name }
end

M.find = function(idx, path)
  local found = {}
  for _, notify in ipairs(idx.notifies) do
    if notify.path == path and not notify.templated and #lookup.handlers(idx, notify.name) == 0 then
      warn(found, notify, "no_handler", notify.name)
    end
  end
  return found
end

return M
