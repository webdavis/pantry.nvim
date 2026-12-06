local builtin = require("pantry.yamlect.builtin_types")
local openapi_version = require("pantry.yamlect.builtin.openapi_version")
local option_key = require("pantry.yamlect.option_key")

local M = {}

local choices = function(node)
  local names = vim.tbl_keys(node.children)
  table.sort(names)
  return (node.name and node.name .. ": " or "") .. "choose " .. table.concat(names, ", ")
end

local missing = function(node, key)
  if not node.children then
    return node.name .. " is a type; " .. choices(node.parent)
  end
  return ("unknown type field %q; %s"):format(tostring(key), choices(node))
end

local valid_segment = function(segment)
  return segment:find("^[A-Za-z_][A-Za-z0-9_%-]*$") and not segment:find("%-$")
end

local add_type = function(root, name)
  local node, last_byte = root, 0
  for segment in vim.gsplit(name, "%.") do
    if not valid_segment(segment) then
      return nil, ("invalid type segment %q"):format(segment)
    end
    if not node.children then
      return nil, ("%q already names a type"):format(node.name)
    end
    last_byte = last_byte + #segment
    local child = node.children[segment]
    if not child then
      child = { name = name:sub(1, last_byte), parent = node, children = last_byte < #name and {} or nil }
      node.children[segment] = child
    end
    node, last_byte = child, last_byte + 1
  end
  if node.children then
    return nil, ("%q already names a namespace"):format(node.name)
  end
  return true
end

local function valid_schema(value)
  return value == false or (type(value) == "string" and value:find("%S") ~= nil)
end

local add_extra = function(root, extra)
  if type(extra) ~= "table" then
    return nil, ": expected a map of dotted type names to tables"
  end
  local overrides = {}
  for name, definition in pairs(extra) do
    local path = option_key(name, true)
    if type(name) ~= "string" then
      return nil, path .. ": expected a dotted type name as a key"
    end
    if name == "yaml" then
      return nil, path .. ": yaml is reserved"
    end
    if type(definition) ~= "table" then
      return nil, path .. ": expected a table"
    end
    for field in pairs(definition) do
      if field ~= "filetype" and field ~= "schema" then
        return nil, path .. option_key(field) .. ": expected only filetype or schema"
      end
    end

    local filetype = rawget(definition, "filetype")
    if filetype ~= nil and (type(filetype) ~= "string" or not filetype:match("^[A-Za-z0-9_.%-]+$")) then
      return nil, path .. ".filetype: expected a non-empty Neovim filetype"
    end
    local schema = rawget(definition, "schema")
    if schema ~= nil then
      local valid, problem = pcall(vim.validate, path .. ".schema", schema, valid_schema, "a non-blank string or false")
      if not valid then
        return nil, problem
      end
    end
    local added, problem = add_type(root, name)
    if not added then
      return nil, path .. ": " .. problem
    end
    local defaults = builtin[name]
    if schema == nil and defaults then
      schema = defaults.schema
    end
    overrides[name] = {
      filetype = filetype or (defaults and defaults.filetype) or "yaml",
      schema = schema or nil,
    }
  end
  return overrides
end

local same_type = function(left, right)
  return getmetatable(left) == getmetatable(right)
end

local read_only = function()
  error("yamlect types are read-only", 2)
end

local function expose_tree(node, issued)
  local children = node.children and {}
  if children then
    for key, child in pairs(node.children) do
      children[key] = expose_tree(child, issued)
    end
  end
  local mt = {
    __eq = same_type,
    __index = function(_, key)
      local child = children and children[key]
      if not child then
        error(missing(node, key), 2)
      end
      return child
    end,
    __newindex = read_only,
    __tostring = function()
      return node.name or "yamlect types"
    end,
  }
  -- Deep copies retain their type when they reuse the original metatable.
  mt.__metatable = mt
  issued[mt] = node
  return setmetatable({}, mt)
end

local leaf_name = function(node)
  if node.children then
    return nil, choices(node)
  end
  return node.name
end

local name_of = function(root, issued, value)
  local node = type(value) == "table" and issued[getmetatable(value)]
  if not node then
    return nil, "expected a yamlect type; " .. choices(root)
  end
  return leaf_name(node)
end

local find = function(root, text)
  if type(text) ~= "string" then
    return nil, "expected a dotted type name; " .. choices(root)
  end

  local node = root
  for segment in vim.gsplit(text, "%.") do
    if not node.children then
      return nil, missing(node, segment)
    end
    if not valid_segment(segment) then
      return nil, ("invalid type segment %q; %s"):format(segment, choices(node))
    end
    local child = node.children[segment]
    if not child then
      return nil, missing(node, segment)
    end
    node = child
  end
  return leaf_name(node)
end

M.new = function(extra)
  local root, issued = { children = {} }, {}
  for name in pairs(builtin) do
    assert(add_type(root, name))
  end
  local overrides
  if extra ~= nil then
    local problem
    overrides, problem = add_extra(root, extra)
    if not overrides then
      return nil, problem
    end
  end
  local types = expose_tree(root, issued)

  local function definition(name)
    return overrides and overrides[name] or builtin[name]
  end

  return {
    types = types,
    project_types = function()
      local project_issued = {}
      local project_types = expose_tree(root, project_issued)
      return project_types, function(value)
        return name_of(root, project_issued, value)
      end
    end,
    name = function(_, value)
      return name_of(root, issued, value)
    end,
    find = function(_, text)
      return find(root, text)
    end,
    names = function()
      local names = {}
      for _, node in pairs(issued) do
        if not node.children then
          names[#names + 1] = node.name
        end
      end
      table.sort(names)
      return names
    end,
    filetype = function(_, name)
      local entry = definition(name)
      return entry and entry.filetype
    end,
    schema = function(_, name, file, version)
      local entry = definition(name)
      local schema = entry and entry.schema
      if type(schema) == "table" then
        version = version or (file and file.lines and openapi_version(file.lines))
        return schema[version or 3]
      end
      return schema
    end,
  }
end

return M
