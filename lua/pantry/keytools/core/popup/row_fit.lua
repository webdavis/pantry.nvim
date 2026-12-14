local M = {}

M.width = function(row, cells)
  local total = 0
  for _, chunk in ipairs(row) do
    total = total + cells(chunk[1])
  end
  return total
end

M.cut = function(row, room, cells)
  if M.width(row, cells) <= room then
    return row
  end
  local kept = {}
  for _, chunk in ipairs(row) do
    local size = cells(chunk[1])
    if size >= room then
      local start, used = "", cells("…")
      for char in chunk[1]:gmatch("[%z\1-\127\194-\244][\128-\191]*") do
        used = used + cells(char)
        if used > room then
          break
        end
        start = start .. char
      end
      kept[#kept + 1] = { start .. "…", chunk[2] }
      return kept
    end
    kept[#kept + 1] = chunk
    room = room - size
  end
end

return M
