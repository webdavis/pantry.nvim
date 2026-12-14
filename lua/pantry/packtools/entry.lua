local source = require("pantry.packtools.source")
local when = require("pantry.packtools.when")

local M = {}

M.check = function(written, _)
  if type(written) == "string" then
    written = { src = written }
  end
  local read = source.read(written.src)
  local normal = {
    name = written.name or read.name,
    src = read.src,
    version = written.version,
    when = when.read(written.when),
    setup = written.setup,
    wake = written.wake ~= false,
  }
  return normal, {}
end

return M
