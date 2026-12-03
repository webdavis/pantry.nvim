local blocks = require("pantry.blocks")

local M = {}

M.find = function(buf, cursor, direction, count)
  local chain = blocks.chain(buf, cursor)
  local last = #chain
  if direction < 0 then
    while last > 0 and chain[last].line == cursor[1] do
      last = last - 1
    end
  end
  local block = last > 0 and chain[math.max(last - count + 1, 1)]
  if not block then
    return nil
  end
  return direction < 0 and block.line or block.last
end

return M
