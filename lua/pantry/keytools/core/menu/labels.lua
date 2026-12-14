local keys = require("pantry.keytools.core.keys")

local M = {}

M.new = function(written, typed)
  local by_mode = {}
  for mode, labels in pairs(written or {}) do
    by_mode[mode] = by_mode[mode] or {}
    for key, desc in pairs(labels) do
      table.insert(by_mode[mode], { mode = mode, keys = vim.tbl_map(typed, keys.split(key)), desc = desc, label = true })
    end
  end

  return function(mode, records)
    return vim.list_extend({ unpack(by_mode[mode] or {}) }, records)
  end
end

return M
