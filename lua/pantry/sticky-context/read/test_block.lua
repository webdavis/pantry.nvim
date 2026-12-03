local M = {}

local function field(node, name)
  return node:field(name)[1]
end

local function name_of(node, text)
  local name = field(node, "name")
  return name and text(name) or ""
end

local RULES = {
  python = function(node, text)
    if node:type() == "function_definition" then
      local name = name_of(node, text)
      return "function", name:match("^test.*$")
    end
    if node:type() == "class_definition" then
      return "group", name_of(node, text):match("^Test.*$")
    end
  end,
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
