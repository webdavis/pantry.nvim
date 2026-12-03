local DECLARATION_RUNS_ON_LOAD = { lua = true, python = true, ruby = true }

local count_statements = function(blocks, first, last, columns)
  local start, finish = columns and columns.start or 1, columns and columns.finish or math.huge
  local covered, total = 0, 0
  for _, block in ipairs(blocks) do
    local before = block.last < first or block.last == first and block.finish <= start
    local after = block.first > last or block.first == last and block.start >= finish
    if not before and not after then
      total = total + block.statements
      covered = covered + (block.reached and block.statements or 0)
    end
  end
  return { covered = covered, total = total }
end

return function(lines, span, hunks, unmeasured, unit)
  local shift = 0
  for _, hunk in ipairs(hunks) do
    local removed, start, added = hunk[2], hunk[3], hunk[4]
    if added == 0 and start < span.line or added > 0 and start + added <= span.line then
      shift = shift + removed - added
    elseif added == 0 and start < span.last or added > 0 and start <= span.last then
      return nil
    end
  end
  if unit == "statements" then
    return count_statements(lines, span.line + shift, span.last + shift, span.columns)
  end
  local first = span.line + shift
  if span.line < span.last and DECLARATION_RUNS_ON_LOAD[span.language] then
    first = first + 1
  end
  local covered, total = 0, 0
  local last = span.last + shift
  for line = first, last do
    local found = lines[line]
    if found ~= nil and (found or not unmeasured or not unmeasured(line, last)) then
      covered = covered + (found and 1 or 0)
      total = total + 1
    end
  end
  return { covered = covered, total = total }
end
