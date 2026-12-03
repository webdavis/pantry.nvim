local M = {}

local TOOTH = "▼"

local row = function(label, gutter, text)
  if #label >= gutter then
    label = ""
  end
  local pad = math.max(gutter - 1 - #label, 0)
  return {
    text = (" "):rep(pad) .. label .. (" "):rep(gutter - pad - #label) .. text,
    number = { from = pad, to = pad + #label },
  }
end

M.rows = function(lines, layout)
  local rows = {}
  if #lines == 0 then
    return rows
  end
  for index, line in ipairs(lines) do
    rows[index] = row(line.number, layout.gutter, line.text)
  end
  rows[#rows + 1] = row(layout.hidden, layout.gutter, TOOTH:rep(layout.width - layout.gutter))
  return rows
end

return M
