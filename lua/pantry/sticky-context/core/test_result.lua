local M = {}

local function path_of(path)
  return (path:gsub("\\", "/"):gsub("^%./", ""))
end

local function python_identity(record, block)
  local name, parameter = record.name:match("^(.-)(%[.*%])$")
  name = name or record.name
  local file, rest = name:match("^([^:]+%.py)::(.+)$")
  local where = record.file or file
  if where and path_of(where) ~= block.file and path_of(where) ~= block.relative then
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

local PRIORITY = { failed = 2, passed = 1 }

local function newer(result, previous)
  return not previous
    or result.time > previous.time
    or (result.time == previous.time and (PRIORITY[result.status] or 0) > (PRIORITY[previous.status] or 0))
end

M.latest = function(records, block)
  local by_parameter = {}
  for _, record in ipairs(records) do
    local parameter = python_identity(record, block)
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
