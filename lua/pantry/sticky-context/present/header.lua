local M = {}

local TOOTH = "▼"

local CHARACTER = "[%z\1-\127\194-\244][\128-\191]*"

local bytes_in = function(text, columns)
  local bytes = 0
  for character in text:gmatch(CHARACTER) do
    if columns == 0 then
      break
    end
    bytes = bytes + #character
    columns = columns - 1
  end
  return bytes
end

local moved = function(colours, cut, gutter)
  local kept = {}
  for _, span in ipairs(colours or {}) do
    if span.to > cut then
      kept[#kept + 1] =
        { from = math.max(span.from - cut, 0) + gutter, to = span.to - cut + gutter, group = span.group }
    end
  end
  return kept
end

local row = function(label, gutter, text, colours, leftcol)
  local cut = bytes_in(text, leftcol or 0)
  text = text:sub(cut + 1)
  if #label >= gutter then
    label = ""
  end
  local pad = math.max(gutter - 1 - #label, 0)
  return {
    text = (" "):rep(pad) .. label .. (" "):rep(gutter - pad - #label) .. text,
    number = { from = pad, to = pad + #label },
    colours = moved(colours, cut, gutter),
  }
end

M.rows = function(lines, layout)
  local rows = {}
  if #lines == 0 then
    return rows
  end
  for index, line in ipairs(lines) do
    rows[index] = row(tostring(line.number), layout.gutter, line.text, line.colours, layout.leftcol)
    rows[index].line = line.line
  end
  local hidden = layout.hidden > 0 and "+" .. layout.hidden or ""
  local teeth = row(hidden, layout.gutter, TOOTH:rep(layout.width - layout.gutter))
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
