local history = require("pantry.keytools.core.recent")
local typed = require("pantry.keytools.adapters.typed")

local M = {}

M.start = typed.start
M.stop = typed.stop

M.entries = function(buffer, records)
  return history.entries(typed.list(), function(mode)
    return records(mode, buffer)
  end, buffer)
end

return M
