return function(lines, span, hunks)
  local shift = 0
  for _, hunk in ipairs(hunks) do
    local removed, start, added = hunk[2], hunk[3], hunk[4]
    if added == 0 and start < span.line or added > 0 and start + added <= span.line then
      shift = shift + removed - added
    elseif added == 0 and start < span.last or added > 0 and start <= span.last then
      return nil
    end
  end
  local covered, total = 0, 0
  for line = span.line + shift, span.last + shift do
    local found = lines[line]
    if type(found) == "table" then
      covered = covered + found.covered
      total = total + found.total
    elseif found ~= nil then
      covered = covered + (found and 1 or 0)
      total = total + 1
    end
  end
  return { covered = covered, total = total }
end
