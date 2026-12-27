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
  nested_type_identifier = "name",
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

M.TOP_LEVEL = "top level"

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
  if doc.language == "rust" and at and at:type() == "identifier" then
    local parent, following = at:parent(), at:next_sibling()
    local opener = following and following:type() == "token_tree" and following:child(0)
    if parent and parent:type() == "token_tree" and opener and opener:type() == "(" then
      return at
    end
  end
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

M.declaration = function(fn)
  if fn:type() == "unary_operator" then
    fn = fn:field("operand")[1]
  end
  local name = fn:field("name")[1]
  if not name and fn:type() == "call" then
    local arguments = fn:field("arguments")[1] or fn:named_child(1)
    local head = arguments and arguments:named_child(0)
    if head and head:type() == "binary_operator" then
      head = head:field("left")[1]
    end
    name = head and (head:field("target")[1] or head)
  elseif not name then
    local parent = fn:parent()
    if parent and parent:type() == "expression_list" and parent:named_child_count() == 1 then
      local assignment = parent:parent()
      local left = assignment and assignment:named_child(0)
      if left and left:type() == "variable_list" and left:named_child_count() == 1 then
        name = left:named_child(0)
      end
    elseif parent then
      local field = ({ assignment_expression = "left", pair = "key", field = "name", variable_declarator = "name" })[parent:type()]
      name = field and parent:field(field)[1]
    end
  end
  return M.name(name)
end

M.in_body = function(doc, fn, text_of)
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
  if not body and doc.language == "elixir" then
    for child in fn:iter_children() do
      if child:type() == "do_block" then
        body = child
        break
      end
    end
    if not body then
      local arguments = fn:named_child(1)
      local keywords = arguments and arguments:named_child(arguments:named_child_count() - 1)
      if keywords and keywords:type() == "keywords" then
        for pair in keywords:iter_children() do
          local key = pair:field("key")[1]
          if key and text_of(key, doc.source):match("^do:%s*$") then
            body = pair:field("value")[1]
            break
          end
        end
      end
    end
  end
  if body then
    visit(body)
  end
  return found
end

-- The function names of each buffer, kept until the buffer's next edit.
local known = {}

local declared_names = function(doc, text_of)
  local kept = doc.buf and known[doc.buf]
  if kept and kept.tick == doc.tick then
    return kept.names
  end
  local names = {}
  local function visit(node)
    if doc.kind_of(node) == "function" then
      local name = M.declaration(node)
      if name then
        names[text_of(name, doc.source)] = true
      end
    end
    for child in node:iter_children() do
      if child:named() then
        visit(child)
      end
    end
  end
  visit(doc.root)
  if doc.buf and doc.tick then
    known[doc.buf] = { tick = doc.tick, names = names }
  end
  return names
end

-- Names the functions declared in this file that fn calls, once each, in body order.
M.declared_callees = function(doc, fn, text_of)
  local declared = declared_names(doc, text_of)
  local own = M.declaration(fn)
  local seen = { [own and text_of(own, doc.source) or ""] = true }
  local found = {}
  for _, node in ipairs(M.in_body(doc, fn, text_of)) do
    local name = text_of(node, doc.source)
    if declared[name] and not seen[name] then
      seen[name] = true
      found[#found + 1] = name
    end
  end
  return found
end

M.count_by_name = function(doc, name, own, text_of)
  local fields = FIELDS[doc.language]
  local definitions, count, names = 0, 0, {}
  if not fields then
    return definitions, count, names
  end
  local function visit(node, function_name, called, inspect_function)
    if not inspect_function and doc.kind_of(node) == "function" then
      function_name = M.declaration(node)
      if function_name and text_of(function_name, doc.source) == name then
        definitions = definitions + 1
      end
      local found = visit(node, function_name, node == own or nil, true)
      if found and node ~= own then
        count = count + 1
        names[#names + 1] = function_name and text_of(function_name, doc.source)
      end
      return called
    end
    local callee = not called and M.name(callee_of(node, fields))
    if callee and callee ~= function_name and text_of(callee, doc.source) == name then
      called = true
    end
    for child in node:iter_children() do
      if child:named() then
        called = visit(child, function_name, called)
      end
    end
    return called
  end
  if visit(doc.root) then
    count = count + 1
    names[#names + 1] = M.TOP_LEVEL
  end
  return definitions, count, names
end

return M
