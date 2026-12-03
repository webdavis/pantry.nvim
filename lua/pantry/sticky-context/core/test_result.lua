local M = {}

local function path_of(path)
  return (path:gsub("\\", "/"):gsub("^%./", ""))
end

local function same_file(path, block)
  path = path_of(path)
  return path == block.file or path == block.relative
end

local function named(name, block)
  if #block.groups == 0 then
    return name == block.name
  end
  for _, separator in ipairs({ " ", " > ", "::", "." }) do
    if name == table.concat(block.groups, separator) .. separator .. block.name then
      return true
    end
  end
  return false
end

local function bash_identity(record, block)
  if not (record.file and same_file(record.file, block)) then
    return nil
  end
  local title = block.name:gsub("^test_?", ""):gsub("_", " "):gsub("^%l", string.upper)
  if record.name == block.name or record.name == title then
    return ""
  end
end

local function javascript_identity(record, block)
  local file = record.file or record.class
  if file and same_file(file, block) and named(record.name, block) then
    return ""
  end
end

local function lua_identity(record, block)
  local class = block.relative:gsub("/", "."):gsub("%.lua$", "_lua")
  local file_matches = record.file and same_file(record.file, block)
    or not record.file and record.class and record.class:gsub(":%d+$", "") == class
  if file_matches and named(record.name, block) then
    return ""
  end
end

local function python_identity(record, block)
  local name, parameter = record.name:match("^(.-)(%[.*%])$")
  name = name or record.name
  local file, rest = name:match("^([^:]+%.py)::(.+)$")
  local where = record.file or file
  if where and not same_file(where, block) then
    return nil
  end
  local qualified = table.concat(block.groups, "::")
  name = rest or name
  if #block.groups > 0 and name == qualified .. "::" .. block.name then
    return where and (parameter or "") or nil
  end
  local class = block.relative:gsub("%.py$", ""):gsub("/", ".")
  if #block.groups > 0 then
    class = class .. "." .. table.concat(block.groups, ".")
  end
  if name == block.name and (record.class == class or (#block.groups == 0 and where)) then
    return parameter or ""
  end
end

local function rust_identity(record, block)
  if record.file and not same_file(record.file, block) then
    return nil
  end
  if record.file and named(record.name, block) then
    return ""
  end
  local prefix, module = block.relative:match("^(.-)src/(.*)%.rs$")
  if not module then
    local target = block.relative:match("^tests/([^/]+)%.rs$")
    if target and record.class and record.class:match("::([^:]+)$") == target and named(record.name, block) then
      return ""
    end
    return nil
  end
  local package = prefix:match("([^/]+)/$")
  if not record.file and package then
    local crate = record.class and record.class:match("^[^:]+")
    if not crate or crate:gsub("-", "_") ~= package:gsub("-", "_") then
      return nil
    end
  end
  local name = #block.groups > 0 and table.concat(block.groups, "::") .. "::" .. block.name or block.name
  if module ~= "lib" and module ~= "main" then
    name = module:gsub("/mod$", ""):gsub("/", "::") .. "::" .. name
  end
  if record.name == name then
    return ""
  end
end

local function swift_identity(record, block)
  local name = record.name:gsub("%([^()]*%)$", "")
  if record.file and not same_file(record.file, block) then
    return nil
  end
  if record.file and named(name, block) then
    return ""
  end
  local module = block.relative:match("^Tests/([^/]+)/") or block.relative:match("([^/]+)%.swift$")
  local group = table.concat(block.groups, ".")
  local class = #group > 0 and module .. "." .. group or module
  if name == block.name and (record.class == class or (#group > 0 and record.class == group)) then
    return ""
  end
end

local IDENTITIES = {
  bash = bash_identity,
  javascript = javascript_identity,
  lua = lua_identity,
  python = python_identity,
  rust = rust_identity,
  swift = swift_identity,
  typescript = javascript_identity,
  tsx = javascript_identity,
}
local PRIORITY = { failed = 2, passed = 1 }

local function newer(result, previous)
  return not previous
    or result.time > previous.time
    or (result.time == previous.time and (PRIORITY[result.status] or 0) > (PRIORITY[previous.status] or 0))
end

M.latest = function(records, block)
  local identify = IDENTITIES[block.language]
  if not identify then
    return nil
  end
  local by_parameter = {}
  for _, record in ipairs(records) do
    local parameter = identify(record, block)
    if parameter and record.time and newer(record, by_parameter[parameter]) then
      by_parameter[parameter] = record
    end
  end
  local failure, success
  for _, record in pairs(by_parameter) do
    if record.status == "failed" and newer(record, failure) then
      failure = record
    elseif record.status == "passed" and newer(record, success) then
      success = record
    end
  end
  local result = failure or success
  return result and { status = result.status, time = result.time } or nil
end

return M
