local M = {}

local EXPRESSION = { call_expression = "function" }
local JAVASCRIPT = { call_expression = "function", new_expression = "constructor" }
local FIELDS = {
  bash = { command = "name" },
  elixir = { call = "target" },
  go = EXPRESSION,
  javascript = JAVASCRIPT,
  lua = { function_call = "name" },
  python = { call = "function" },
  ruby = { call = "method" },
  rust = EXPRESSION,
  swift = { call_expression = 0 },
  tsx = JAVASCRIPT,
  typescript = JAVASCRIPT,
  zig = EXPRESSION,
}

local MEMBER = {
  attribute = "attribute",
  dot = "right",
  dot_index_expression = "field",
  field_expression = "field",
  generic_function = "function",
  member_expression = "property",
  method_index_expression = "method",
  navigation_expression = "suffix",
  scoped_identifier = "name",
  selector_expression = "field",
}

local callee_of = function(node, fields)
  local field = fields[node:type()]
  if field == 0 then
    return node:named_child(0)
  end
  return field and node:field(field)[1]
end

M.name = function(node)
  while node do
    local field = MEMBER[node:type()]
    if field then
      node = node:field(field)[1] or node:named_child(node:named_child_count() - 1)
    elseif node:type() == "command_name" or node:type() == "navigation_suffix" then
      node = node:named_child(0)
    else
      return node:named_child_count() == 0 and node or nil
    end
  end
end

M.at = function(doc, row, col)
  local fields = FIELDS[doc.language]
  if not fields then
    return nil
  end
  local at = doc.root:named_descendant_for_range(row, col, row, col + 1)
  local node = at
  while node do
    local callee = callee_of(node, fields)
    if callee then
      local name = M.name(callee)
      return (at == callee or at == name) and node or nil
    end
    if doc.kind_of(node) == "function" then
      break
    end
    node = node:parent()
  end
end

M.enclosing = function(doc, node)
  while node and doc.kind_of(node) ~= "function" do
    node = node:parent()
  end
  return node
end

M.in_body = function(doc, fn)
  local found = {}
  local fields = FIELDS[doc.language]
  if not fields then
    return found
  end
  local function visit(node)
    if doc.kind_of(node) == "function" then
      return
    end
    local name = M.name(callee_of(node, fields))
    if name then
      found[#found + 1] = name
    end
    for child in node:iter_children() do
      if child:named() then
        visit(child)
      end
    end
  end
  local body = fn:field("body")[1]
  if body then
    visit(body)
  end
  return found
end

return M
