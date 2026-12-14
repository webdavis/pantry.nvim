local history = require("pantry.keytools.core.recent")
local index = require("pantry.keytools.adapters.index")
local keymaps = require("pantry.keytools.adapters.keymaps")
local keys = require("pantry.keytools.core.keys")
local menu_keys = require("pantry.keytools.adapters.menu_keys")
local plugins = require("pantry.keytools.adapters.plugins")
local prefix = require("pantry.keytools.adapters.prefix")
local typed = require("pantry.keytools.adapters.typed")

local M = {}

local records = keys.menu_records({
  read = keymaps.read,
  roots = plugins.roots,
  index_lines = index.lines,
  typed = menu_keys.typed,
  prefix_desc = prefix.desc,
})

M.start = typed.start
M.stop = typed.stop

M.entries = function(buffer)
  return history.entries(typed.list(), function(mode)
    return records(mode, buffer)
  end, buffer)
end

return M
