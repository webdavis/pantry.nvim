local M = {}

local number_width = function(groups)
  local last = 0
  for _, group in ipairs(groups) do
    last = math.max(last, group.matches[#group.matches].row + 1)
  end
  return #tostring(last)
end

M.rows = function(groups, headed)
  local width = number_width(groups)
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
      table.insert(lines, ("%" .. width .. "d  %s"):format(match.row + 1, line:sub(trim + 1)))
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
