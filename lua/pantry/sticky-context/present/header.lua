local placing = require("pantry.sticky-context.present.placing")

local M = {}

local TOOTH = "▼"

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

local append = function(row_of_line, facts, position)
  row_of_line.facts = {}
  for index, fact in ipairs(facts) do
    local gap = placing.gap(position, index)
    local from = #row_of_line.text + #gap
    row_of_line.text = row_of_line.text .. gap .. fact.text
    row_of_line.facts[index] = { from = from, to = #row_of_line.text, trouble = fact.trouble }
  end
end

local row = function(label, gutter, text, colours, cut, padding)
  cut = cut or 0
  padding = padding or 0
  text = cut > 0 and text:sub(cut + 1) or text
  if #label >= gutter then
    label = ""
  end
  local pad = math.max(gutter - 1 - #label, 0)
  return {
    text = (" "):rep(pad) .. label .. (" "):rep(gutter - pad - #label + padding) .. text,
    number = { from = pad, to = pad + #label },
    colours = moved(colours, cut, gutter + padding),
  }
end

M.rows = function(lines, layout)
  local rows = {}
  if #lines == 0 then
    return rows
  end
  for index, line in ipairs(lines) do
    rows[index] = row(tostring(line.number), layout.gutter, line.text, line.colours, line.cut, line.padding)
    rows[index].line = line.line
    rows[index].lit = line.line == layout.lit
  end
  if layout.test_facts then
    append(rows[layout.test_facts.row], layout.test_facts.beside, "beside")
  end
  if layout.facts then
    append(rows[layout.facts.row], layout.facts.beside, "beside")
    if #layout.facts.below > 0 then
      local under = row("", layout.gutter, "")
      append(under, layout.facts.below, "below")
      table.insert(rows, layout.facts.row + 1, under)
    end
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
