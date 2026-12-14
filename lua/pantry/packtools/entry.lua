local source = require("pantry.packtools.source")
local when = require("pantry.packtools.when")

local M = {}

local origin_of = function(written)
  if written.dir then
    return { dir = written.dir, name = written.dir:match("([^/]+)/*$") }
  end
  return source.read(written.src)
end

local fields = { src = true, dir = true, name = true, version = true, when = true, setup = true, wake = true }

local kinds = { string = "text", ["function"] = "a function", boolean = "true or false" }

local typed = function(written, field, kind, found)
  local value = written[field]
  if value == nil or type(value) == kind then
    return value
  end
  found[#found + 1] = { field = field, message = "must be " .. kinds[kind] }
end

M.check = function(written, _)
  if type(written) == "string" then
    written = { src = written }
  end
  local origin = origin_of(written)
  local found = {}
  for field in pairs(written) do
    if not fields[field] then
      found[#found + 1] = { field = tostring(field), message = "is not a field packtools knows" }
    end
  end
  local loads, wrong = when.read(written.when)
  if wrong then
    found[#found + 1] = { field = "when", message = wrong }
  end
  local name = typed(written, "name", "string", found) or origin.name
  local normal = {
    name = name,
    src = origin.src,
    dir = origin.dir,
    version = typed(written, "version", "string", found),
    when = loads,
    setup = typed(written, "setup", "function", found),
    wake = typed(written, "wake", "boolean", found) ~= false,
  }
  for _, problem in ipairs(found) do
    problem.plugin = name
  end
  return normal, found
end

return M
