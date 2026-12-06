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

local add_type = function(root, name)
  local node = root
  for segment, next_byte in name:gmatch("([^.]+)()") do
    local child = node.children[segment]
    if not child then
      child = { name = name:sub(1, next_byte - 1), parent = node, children = next_byte <= #name and {} or nil }
      node.children[segment] = child
    end
    node = child
  end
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

local valid_segment = function(segment)
  return segment:find("^[A-Za-z_][A-Za-z0-9_%-]*$") and not segment:find("%-$")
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

M.new = function()
  local root, issued = { children = {} }, {}
  for name in pairs(builtin) do
    add_type(root, name)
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
      return builtin[name]
    end,
  }
end

return M
