local registers = require("pantry.keytools.core.values.registers")

local M = {}

local REGISTERS = { n = '"', x = '"', i = "<C-R>", c = "<C-R>" }

M.new = function(ports)
  local values = { prefixes = {} }
  for mode, key in pairs(REGISTERS) do
    values.prefixes[#values.prefixes + 1] = { mode = mode, key = key }
  end

  values.rows = function(mode, keys, rows)
    if #keys == 1 and REGISTERS[mode] == keys[1] then
      return registers.rows(ports.registers())
    end
    return vim.tbl_map(function(row)
      return row.object and vim.tbl_extend("force", row, { value = ports.taken(row.object) }) or row
    end, rows)
  end

  return values
end

return M
