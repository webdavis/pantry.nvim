local cut = require("pantry.cut")

local M = {}

local cells = vim.api.nvim_strwidth

M.path = function(path, room)
  if cells(path) <= room then
    return path
  end
  local rest = path
  local shorter = rest:match("^[^/]*/(.+)$")
  while shorter do
    rest = shorter
    if cells("…/" .. rest) <= room then
      return "…/" .. rest
    end
    shorter = rest:match("^[^/]*/(.+)$")
  end
  return cut.left(rest, room)
end

M.segments = function(segments, room)
  local kept, used = {}, 0
  for _, segment in ipairs(segments) do
    local width = cells(segment[1])
    if used + width > room then
      local shortened = vim.deepcopy(segment)
      shortened[1] = cut.right(segment[1], room - used)
      if shortened[1] ~= "" then
        table.insert(kept, shortened)
      end
      return kept
    end
    table.insert(kept, segment)
    used = used + width
  end
  return kept
end

return M
