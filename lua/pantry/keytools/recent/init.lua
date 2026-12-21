local typed = require("pantry.keytools.adapters.typed")

local M = {}

M.start = typed.start
M.stop = typed.stop

M.entries = function(buffer, records)
  return require("pantry.keytools.core.recent").entries(typed.list(), function(mode)
    return records(mode, buffer)
  end, buffer)
end

return M
