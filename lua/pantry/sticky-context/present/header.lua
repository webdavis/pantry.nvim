local M = {}

local in_gutter = function(label, gutter)
  return (" "):rep(gutter - 1 - #label) .. label .. " "
end

M.rows = function(lines, layout)
  local rows = {}
  for index, line in ipairs(lines) do
    rows[index] = { text = in_gutter(line.number, layout.gutter) .. line.text }
  end
  return rows
end

return M
