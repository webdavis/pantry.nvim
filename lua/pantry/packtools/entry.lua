local source = require("pantry.packtools.source")

local M = {}

M.check = function(written, _)
  local read = source.read(written)
  return { name = read.name, src = read.src, when = "late", wake = true }, {}
end

return M
