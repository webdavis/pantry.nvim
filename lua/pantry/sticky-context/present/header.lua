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

local add_parts = function(row_of_line, parts)
  row_of_line.spans = row_of_line.spans or {}
  for _, part in ipairs(parts) do
    local from = #row_of_line.text
    row_of_line.text = row_of_line.text .. part[1]
    if part[2] then
      row_of_line.spans[#row_of_line.spans + 1] = { from = from, to = #row_of_line.text, group = part[2] }
    end
  end
end

local append = function(row_of_line, facts)
  for _, fact in ipairs(facts) do
    row_of_line.text = row_of_line.text .. "  "
    add_parts(row_of_line, fact.parts)
  end
end

local add_teeth = function(teeth_row, count)
  for _ = 1, count do
    local from = #teeth_row.text
    teeth_row.text = teeth_row.text .. TOOTH
    teeth_row.teeth[#teeth_row.teeth + 1] = { from = from, to = from + #TOOTH }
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
    append(rows[layout.test_facts.row], layout.test_facts.beside)
  end
  local facts = layout.facts or {}
  if facts.beside then
    append(rows[facts.row], facts.beside)
  end
  local line = facts.line
  local span = layout.width - layout.gutter
  if line then
    local fact_row = row("", layout.gutter, "")
    add_parts(fact_row, line.parts)
    fact_row.text = fact_row.text .. (" "):rep(span - line.columns)
    fact_row.band = { from = layout.gutter, to = #fact_row.text }
    rows[#rows + 1] = fact_row
  end
  local hidden = layout.hidden > 0 and "+" .. layout.hidden or ""
  local teeth = row(hidden, layout.gutter, "")
  teeth.teeth = {}
  teeth.active = layout.active ~= false
  add_teeth(teeth, span)
  rows[#rows + 1] = teeth
  return rows
end

return M
