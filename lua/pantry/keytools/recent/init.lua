local history = require("pantry.keytools.core.recent")
local menu_keys = require("pantry.keytools.adapters.menu_keys")
local typed = require("pantry.keytools.adapters.typed")

local M = {}

M.start = typed.start
M.stop = typed.stop

M.entries = function(buffer)
  return history.entries(typed.list(), function(mode)
    return menu_keys.read(mode, buffer)
  end, buffer)
end

return M
