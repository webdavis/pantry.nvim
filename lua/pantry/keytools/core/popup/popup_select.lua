local M = {}

M.of = function(sources, selected)
  if not selected then
    return nil
  end
  local lines = {}
  for line, row in ipairs(sources) do
    lines[#lines + 1] = row and line or nil
  end
  if #lines == 0 then
    return nil
  end
  local chosen = math.min(selected, #lines)
  return { selected = chosen, at = lines[chosen], row = sources[lines[chosen]] }
end

M.page_showing = function(at, page, room, count)
  if count <= room then
    return page
  end
  local half = math.max(1, math.floor(room / 2))
  local top = math.min(page * half, count - room)
  if at > top and at <= top + room then
    return page
  end
  return math.max(0, math.ceil((at - room) / half))
end

return M
