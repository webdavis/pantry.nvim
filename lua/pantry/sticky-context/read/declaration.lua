local M = {}

M.statement_of = function(node)
  local parent = node:parent()
  while parent and parent:parent() and parent:start() == node:start() and parent:end_() == node:end_() do
    node, parent = parent, parent:parent()
  end
  return node
end

local summary = function(text, prefix)
  for line in text:gmatch("[^\n]+") do
    local cleaned = line:gsub(prefix, ""):match("^%s*(.-)%s*$")
    if cleaned ~= "" and not cleaned:match("^@") then
      return cleaned
    end
  end
end

local docstring = function(node, text_of)
  local body = node:field("body")[1]
  local first = body and body:named_child(0)
  while first and first:type() == "comment" do
    first = first:next_named_sibling()
  end
  local string_node = first and first:type() == "expression_statement" and first:named_child(0)
  if not string_node or string_node:type() ~= "string" then
    return nil
  end
  local start = string_node:named_child(0)
  if not start or text_of(start):match("^[bBfF]") then
    return nil
  end
  for child in string_node:iter_children() do
    if child:type() == "string_content" then
      return summary(text_of(child), "^$")
    end
  end
end

local doc_line = function(text)
  return text:match("^%-%-%-([^%-].*)") or text:match("^///([^/].*)")
end

M.doc_of = function(node, text_of)
  if node:type() == "function_definition" then
    local found = docstring(node, text_of)
    if found then
      return found
    end
  end
  local statement = M.statement_of(node)
  local row = statement:start()
  local at = statement:prev_named_sibling()
  local found
  while at do
    local last, column = at:end_()
    if last - (column == 0 and 1 or 0) ~= row - 1 then
      break
    end
    if at:type():find("comment", 1, true) then
      local previous = at:prev_named_sibling()
      if previous then
        local previous_row, previous_column = previous:end_()
        if previous_row == at:start() and previous_column > 0 then
          break
        end
      end
      local text = text_of(at)
      local block = text:match("^/%*%*([^*].-)%*/$")
      if block then
        return summary(block, "^%s*%*%s?") or found
      end
      local line = doc_line(text)
      if not line and text ~= "---" and text ~= "///" then
        break
      end
      found = (line and summary(line, "^$")) or found
    elseif at:type() ~= "attribute_item" then
      break
    end
    row, at = at:start(), at:prev_named_sibling()
  end
  return found
end

return M
