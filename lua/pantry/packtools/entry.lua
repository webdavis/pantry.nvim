local source = require("pantry.packtools.source")
local when = require("pantry.packtools.when")

local M = {}

local origin_of = function(written)
  if written.dir then
    return { dir = written.dir, name = written.dir:match("([^/]+)/*$") }
  end
  return source.read(written.src)
end

M.check = function(written, _)
  if type(written) == "string" then
    written = { src = written }
  end
  local origin = origin_of(written)
  local normal = {
    name = written.name or origin.name,
    src = origin.src,
    dir = origin.dir,
    version = written.version,
    when = when.read(written.when),
    setup = written.setup,
    wake = written.wake ~= false,
  }
  return normal, {}
end

return M
