local M = {}

local TOOTH = "▼"

local past_gutter = function(colours, gutter)
  local moved = {}
  for index, span in ipairs(colours or {}) do
    moved[index] = { from = span.from + gutter, to = span.to + gutter, group = span.group }
  end
  return moved
end

local row = function(label, gutter, text, colours)
  if #label >= gutter then
    label = ""
  end
  local pad = math.max(gutter - 1 - #label, 0)
  return {
    text = (" "):rep(pad) .. label .. (" "):rep(gutter - pad - #label) .. text,
    number = { from = pad, to = pad + #label },
    colours = past_gutter(colours, gutter),
  }
end

M.rows = function(lines, layout)
  local rows = {}
  if #lines == 0 then
    return rows
  end
  for index, line in ipairs(lines) do
    rows[index] = row(line.number, layout.gutter, line.text, line.colours)
  end
  local teeth = row(layout.hidden, layout.gutter, TOOTH:rep(layout.width - layout.gutter))
  teeth.teeth = {}
  teeth.active = layout.active ~= false
  for tooth = 1, layout.width - layout.gutter do
    local from = layout.gutter + (tooth - 1) * #TOOTH
    teeth.teeth[tooth] = { from = from, to = from + #TOOTH }
  end
  rows[#rows + 1] = teeth
  return rows
end

return M
