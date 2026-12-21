local keys = require("pantry.packtools.core.keys")
local validate = require("pantry.validate")
local source = require("pantry.packtools.core.source")
local when = require("pantry.packtools.core.when")

local M = {}

local fields = {
  src = true,
  dir = true,
  name = true,
  version = true,
  hold = true,
  when = true,
  setup = true,
  wake = true,
  build = true,
  keys = true,
  cmds = true,
}

local kinds = { string = "text", ["function"] = "a function", boolean = "true or false" }

local typed = function(written, field, kind, found)
  local value = written[field]
  if value == nil or type(value) == kind then
    return value
  end
  found[#found + 1] = { field = field, message = "must be " .. kinds[kind] }
end

local origin_of = function(written, found)
  local before = #found
  local dir = typed(written, "dir", "string", found)
  local src = typed(written, "src", "string", found)
  if #found > before then
    return nil
  end
  if dir and src then
    found[#found + 1] = { field = "dir", message = "cannot be set beside src" }
    return nil
  end
  if dir then
    return { dir = dir, name = dir:match("([^/]+)/*$") }
  end
  if src == nil then
    found[#found + 1] = { field = "src", message = "is missing, and so is dir" }
    return nil
  end
  local origin, wrong = source.read(src)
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

local version_of = function(written, found)
  local version = written.version
  if version == nil or type(version) == "string" or (type(version) == "table" and version.from) then
    return version
  end
  found[#found + 1] = { field = "version", message = "must be text or a version range" }
end

local hold_of = function(written, found)
  local hold = typed(written, "hold", "string", found)
  if hold == nil or written.version ~= nil then
    return hold
  end
  found[#found + 1] = { field = "hold", message = "needs a version to hold the plugin at" }
end

local build_of = function(written, found)
  local build = written.build
  if build == nil or type(build) == "string" or type(build) == "function" or validate.argv(build) then
    return build
  end
  found[#found + 1] = { field = "build", message = "must be a shell command, a list of arguments or a function" }
end

local keys_of = function(written, found)
  local read, wrong = keys.read(written.keys)
  for _, message in ipairs(wrong) do
    found[#found + 1] = { field = "keys", message = message }
  end
  return read
end

local cmds_of = function(written, found)
  local cmds = written.cmds
  if cmds == nil or validate.argv(cmds) then
    return cmds
  end
  found[#found + 1] = { field = "cmds", message = "must be a list of command names" }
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
    version = version_of(written, found),
    hold = hold_of(written, found),
    when = loads,
    setup = typed(written, "setup", "function", found),
    wake = typed(written, "wake", "boolean", found) ~= false,
    build = build_of(written, found),
    keys = keys_of(written, found),
    cmds = cmds_of(written, found),
  }
end

M.check = function(written, place)
  if type(written) == "string" then
    written = { src = written }
  end
  if type(written) ~= "table" then
    return nil, { { plugin = place, message = "must be owner/repo, an address or a table" } }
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
