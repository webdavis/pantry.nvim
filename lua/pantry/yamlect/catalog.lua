local M = {}

local builtin = {
  ["ansible.galaxy"] = "yaml.ansible",
  ["ansible.handlers"] = "yaml.ansible",
  ["ansible.inventory"] = "yaml.ansible",
  ["ansible.meta"] = "yaml.ansible",
  ["ansible.playbook"] = "yaml.ansible",
  ["ansible.requirements"] = "yaml.ansible",
  ["ansible.rulebook"] = "yaml.ansible",
  ["ansible.tasks"] = "yaml.ansible",
  ["ansible.vars"] = "yaml.ansible",
  cloudformation = "yaml",
  ["docker-compose"] = "yaml.docker-compose",
  ["github.action"] = "yaml",
  ["github.dependabot"] = "yaml",
  ["github.workflow"] = "yaml",
  gitlab = "yaml.gitlab",
  ["helm.chart"] = "yaml",
  ["helm.template"] = "helm",
  ["helm.values"] = "yaml.helm-values",
  kubernetes = "yaml",
  openapi = "yaml",
  yaml = "yaml",
}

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

local add_extra = function(root, extra)
  if type(extra) ~= "table" then
    return nil, ": expected a map of dotted type names to tables"
  end
  local filetypes = {}
  for name, definition in pairs(extra) do
    if type(name) ~= "string" then
      return nil, ": expected a dotted type name as a key"
    end
    local path = ("[%q]"):format(name)
    if name == "yaml" then
      return nil, path .. ": yaml is reserved"
    end
    if type(definition) ~= "table" then
      return nil, path .. ": expected a table"
    end
    for field in pairs(definition) do
      if field ~= "filetype" then
        return nil, path .. ": expected only filetype"
      end
    end

    local filetype = rawget(definition, "filetype")
    if filetype ~= nil and (type(filetype) ~= "string" or not filetype:match("^[A-Za-z0-9_.%-]+$")) then
      return nil, path .. ".filetype: expected a non-empty Neovim filetype"
    end
    local added, problem = add_type(root, name)
    if not added then
      return nil, path .. ": " .. problem
    end
    filetypes[name] = filetype or "yaml"
  end
  return filetypes
end

local same_type = function(left, right)
  return getmetatable(left) == getmetatable(right)
end

local read_only = function()
  error("yamlect types are read-only", 2)
end

local function expose_tree(node, issued)
  local mt = {
    __eq = same_type,
    __index = function(_, key)
      local child = node.children and node.children[key]
      if not child then
        error(missing(node, key), 2)
      end
      return child.value
    end,
    __newindex = read_only,
    __tostring = function()
      return node.name or "yamlect types"
    end,
  }
  -- Deep copies retain their type when they reuse the original metatable.
  mt.__metatable = mt
  issued[mt] = node
  node.value = setmetatable({}, mt)
  if node.children then
    for _, child in pairs(node.children) do
      expose_tree(child, issued)
    end
  end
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
  expose_tree(root, issued)

  return {
    types = root.value,
    name = function(_, value)
      return name_of(root, issued, value)
    end,
    find = function(_, text)
      return find(root, text)
    end,
    filetype = function(_, name)
      return overrides and overrides[name] or builtin[name]
    end,
  }
end

return M
