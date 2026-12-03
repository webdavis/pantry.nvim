local blocks = require("pantry.blocks")

local M = {}

M.find = function(buf, cursor, _, count)
  local chain = blocks.chain(buf, cursor)
  local block = chain[math.max(#chain - count + 1, 1)]
  if not block then
    return nil
  end
  return block.line
end

return M
