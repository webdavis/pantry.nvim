local history = require("pantry.keytools.core.recent")
local keys = require("pantry.keytools.core.keys")
local menu_keys = require("pantry.keytools.adapters.menu_keys")
local typed = require("pantry.keytools.adapters.typed")

local M = {}

local modes = { "n", "x", "o", "i" }

M.start = typed.start
M.stop = typed.stop

M.entries = function(buffer)
  local lookup = {}
  for _, mode in ipairs(modes) do
    lookup[mode] = history.lookup(keys.table(menu_keys.read(mode, buffer)).records(mode, buffer))
  end
  return history.of(typed.list(), lookup)
end

return M
