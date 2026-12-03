local M = {}

local function field(node, name)
  return node:field(name)[1]
end

local function name_of(node, text)
  local name = field(node, "name")
  return name and text(name) or ""
end

local LUA_CALLS = {
  it = "function",
  pending = "function",
  describe = "group",
  context = "group",
  insulate = "group",
  expose = "group",
}

local JS_CALLS = {
  it = "function",
  test = "function",
  fit = "function",
  xit = "function",
  xtest = "function",
  describe = "group",
  fdescribe = "group",
  xdescribe = "group",
  suite = "group",
}

local function string_literal(node, text)
  if not node or node:type() ~= "string" then
    return nil
  end
  local content = field(node, "content")
  if content then
    return text(content)
  end
  return text(node):match("^[\"'](.*)[\"']$")
end

local function javascript(node, text)
  if node:type() ~= "call_expression" then
    return nil
  end
  local callee = field(node, "function")
  while callee and callee:type() ~= "identifier" do
    callee = field(callee, "object") or field(callee, "function")
  end
  local kind = callee and JS_CALLS[text(callee)]
  local args = kind and field(node, "arguments")
  if args then
    for child in args:iter_children() do
      if child:type() == "arrow_function" or child:type() == "function_expression" then
        return kind, string_literal(args:named_child(0), text)
      end
    end
  end
end

local function swift_test(node, text, name)
  local modifiers = node:named_child(0)
  if modifiers and modifiers:type() == "modifiers" then
    for child in modifiers:iter_children() do
      local attribute = child:type() == "attribute" and child:named_child(0)
      if attribute and (text(attribute) == "Test" or text(attribute) == "Testing.Test") then
        return name
      end
    end
  end
  if name:match("^test") then
    local enclosing = node:parent()
    while enclosing and enclosing:type() ~= "class_declaration" do
      enclosing = enclosing:parent()
    end
    if enclosing then
      for child in enclosing:iter_children() do
        if child:type() == "inheritance_specifier" then
          local base = field(child, "inherits_from")
          if base and text(base):match("XCTestCase$") then
            return name
          end
        end
      end
    end
  end
end

local RULES = {
  bash = function(node, text, file)
    if node:type() == "function_definition" then
      local name = file:match("[tT]est%.sh$") and name_of(node, text):match("^test.*$")
      return "function", name
    end
  end,
  javascript = javascript,
  lua = function(node, text)
    if node:type() ~= "function_call" then
      return nil
    end
    local kind = LUA_CALLS[name_of(node, text)]
    local args = kind and field(node, "arguments")
    if args and args:named_child_count() >= 2 and args:named_child(1):type() == "function_definition" then
      return kind, string_literal(args:named_child(0), text)
    end
  end,
  python = function(node, text)
    if node:type() == "function_definition" then
      local name = name_of(node, text)
      return "function", name:match("^test.*$")
    end
    if node:type() == "class_definition" then
      return "group", name_of(node, text):match("^Test.*$")
    end
  end,
  rust = function(node, text)
    if node:type() == "mod_item" then
      return "group", name_of(node, text)
    end
    if node:type() ~= "function_item" then
      return nil
    end
    local sibling = node:prev_named_sibling()
    while sibling do
      local kind = sibling:type()
      if kind == "attribute_item" then
        local attribute = text(sibling):match("^#%s*%[%s*([%w_:]+)")
        local name = attribute and attribute:match("([%w_]+)$")
        if name == "test" or name == "rstest" or name == "test_case" then
          return "function", name_of(node, text)
        end
      elseif kind ~= "line_comment" and kind ~= "block_comment" then
        break
      end
      sibling = sibling:prev_named_sibling()
    end
    return "function"
  end,
  swift = function(node, text)
    if node:type() == "class_declaration" then
      return "group", name_of(node, text)
    end
    if node:type() == "function_declaration" then
      return "function", swift_test(node, text, name_of(node, text))
    end
  end,
  typescript = javascript,
  tsx = javascript,
}

M.at = function(root, language, cursor, file, text)
  local rule = RULES[language]
  if not rule then
    return nil
  end
  local row = cursor[1] - 1
  local node = root:named_descendant_for_range(row, cursor[2], row, cursor[2])
  local block
  while node do
    local kind, name = rule(node, text, file, root)
    if kind == "function" and not block then
      if not name or name == "" then
        return nil
      end
      local first, column = node:start()
      block = { name = name, groups = {}, line = first + 1, column = column }
    elseif kind == "group" and name and name ~= "" and block then
      table.insert(block.groups, 1, name)
    end
    node = node:parent()
  end
  return block
end

return M
