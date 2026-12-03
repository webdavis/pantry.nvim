local M = {}

local TOOTH = "▼"

local in_gutter = function(label, gutter)
  return (" "):rep(gutter - 1 - #label) .. label .. " "
end

M.rows = function(lines, layout)
  local rows = {}
  if #lines == 0 then
    return rows
  end
  for index, line in ipairs(lines) do
    rows[index] = { text = in_gutter(line.number, layout.gutter) .. line.text }
  end
  rows[#rows + 1] = { text = in_gutter(layout.hidden, layout.gutter) .. TOOTH:rep(layout.width - layout.gutter) }
  return rows
end

return M
