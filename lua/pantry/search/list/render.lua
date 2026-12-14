local M = {}

local where = function(match)
  return (match.row + 1) .. ":" .. (match.col + 1)
end

local label_width = function(groups)
  local widest = 0
  for _, group in ipairs(groups) do
    for _, match in ipairs(group.matches) do
      widest = math.max(widest, #where(match))
    end
  end
  return widest
end

M.rows = function(groups, headed)
  local width = label_width(groups)
  local lines, marks, places = {}, {}, {}
  for _, group in ipairs(groups) do
    if headed then
      table.insert(lines, group.name)
      table.insert(marks, { #lines - 1, 0, #group.name, "PantrySearchListFile" })
    end
    local trims = {}
    for _, match in ipairs(group.matches) do
      local line = group.lines[match.row + 1]
      trims[match.row] = trims[match.row] or math.min(#line:match("^%s*"), match.col)
      local trim = trims[match.row]
      local shift = width + 2 - trim
      table.insert(lines, ("%" .. width .. "s  %s"):format(where(match), line:sub(trim + 1)))
      places[#lines] = { buf = group.buf, match = match, shift = shift }
      table.insert(marks, { #lines - 1, 0, width, "PantrySearchListLine" })
      table.insert(marks, { #lines - 1, match.col + shift, match.end_col + shift, "PantrySearchListMatch" })
    end
  end
  return { lines = lines, marks = marks, places = places, text_col = width + 2 }
end

M.title = function(pattern, groups)
  local count = 0
  for _, group in ipairs(groups) do
    count = count + #group.matches
  end
  return ('matches for "%s" (%d)'):format(pattern, count)
end

M.line_of = function(places, buf, match)
  for line, place in pairs(places) do
    if place.buf == buf and place.match == match then
      return line
    end
  end
end

return M
