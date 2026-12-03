local blocks = require("pantry.blocks")

local M = {}

M.find = function(buf, cursor, direction, count)
  local chain = blocks.chain(buf, cursor)
  local block = chain[math.max(#chain - count + 1, 1)]
  if not block then
    return nil
  end
  return direction < 0 and block.line or block.last
end

return M
