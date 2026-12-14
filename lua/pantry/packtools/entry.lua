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
  local found = {}
  local name = origin.name
  if type(written.name) == "string" then
    name = written.name
  elseif written.name ~= nil then
    found[#found + 1] = { field = "name", message = "must be text" }
  end
  local version = written.version
  if version ~= nil and type(version) ~= "string" then
    version = nil
    found[#found + 1] = { field = "version", message = "must be text" }
  end
  local normal = {
    name = name,
    src = origin.src,
    dir = origin.dir,
    version = version,
    when = when.read(written.when),
    setup = written.setup,
    wake = written.wake ~= false,
  }
  for _, problem in ipairs(found) do
    problem.plugin = name
  end
  return normal, found
end

return M
