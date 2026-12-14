local builtin_keys = require("pantry.keytools.core.keys.builtin_keys")
local owner = require("pantry.keytools.core.keys.owner")

local M = {}

M.reader = function(ports)
  local own_keys

  local typed = function(record)
    return vim.tbl_extend("force", record, { keys = vim.tbl_map(ports.typed, record.keys) })
  end

  return function(mode, buffer)
    own_keys = own_keys or vim.tbl_map(typed, builtin_keys.read(ports.index_lines()))
    local records = vim.tbl_filter(function(record)
      return record.desc ~= ports.prefix_desc
    end, owner.named(ports.read({ mode }, buffer), ports.roots()))
    return vim.list_extend(
      records,
      vim.tbl_filter(function(record)
        return record.mode == mode
      end, own_keys)
    )
  end
end

return M
