local M = {}

M.of = function(body, room, page)
  if #body <= room then
    return body, 0, 0
  end
  local half = math.max(1, math.floor(room / 2))
  page = math.max(0, math.min(page, math.ceil((#body - room) / half)))
  local top = math.min(page * half, #body - room)
  return { unpack(body, top + 1, top + room) }, page, top
end

return M
