local M = {}

local LINE_BREAK = "↵"

M.rows = function(registers)
  local rows = {}
  for _, register in ipairs(registers) do
    if register.text ~= "" then
      rows[#rows + 1] = { key = register.name, kind = "mapping", value = (register.text:gsub("\n", LINE_BREAK)) }
    end
  end
  return rows
end

return M
