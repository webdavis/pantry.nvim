local source = require("pantry.packtools.source")
local when = require("pantry.packtools.when")

local M = {}

local fields = { src = true, dir = true, name = true, version = true, when = true, setup = true, wake = true }

local kinds = { string = "text", ["function"] = "a function", boolean = "true or false" }

local typed = function(written, field, kind, found)
  local value = written[field]
  if value == nil or type(value) == kind then
    return value
  end
  found[#found + 1] = { field = field, message = "must be " .. kinds[kind] }
end

local origin_of = function(written, found)
  if written.dir then
    return { dir = written.dir, name = written.dir:match("([^/]+)/*$") }
  end
  if written.src == nil then
    found[#found + 1] = { field = "src", message = "is missing, and so is dir" }
    return nil
  end
  local origin, wrong = source.read(written.src)
  if wrong then
    found[#found + 1] = { field = "src", message = wrong }
  end
  return origin
end

local unknown = function(written, found)
  for field in pairs(written) do
    if not fields[field] then
      found[#found + 1] = { field = tostring(field), message = "is not a field packtools knows" }
    end
  end
end

local normal_of = function(written, origin, name, found)
  local loads, wrong = when.read(written.when)
  if wrong then
    found[#found + 1] = { field = "when", message = wrong }
  end
  return {
    name = name,
    src = origin.src,
    dir = origin.dir,
    version = typed(written, "version", "string", found),
    when = loads,
    setup = typed(written, "setup", "function", found),
    wake = typed(written, "wake", "boolean", found) ~= false,
  }
end

M.check = function(written, place)
  if type(written) == "string" then
    written = { src = written }
  end
  local found = {}
  unknown(written, found)
  local name = typed(written, "name", "string", found)
  local origin = origin_of(written, found)
  local normal = origin and normal_of(written, origin, name or origin.name, found)
  for _, problem in ipairs(found) do
    problem.plugin = normal and normal.name or name or place
  end
  return normal, found
end

return M
