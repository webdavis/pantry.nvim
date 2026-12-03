local M = {}

local function assignment_of(node)
  local parent = node:parent()
  if parent:type() == "string" or parent:type() == "array" then
    if parent:named_child_count() == 1 then
      return assignment_of(parent)
    end
  elseif parent:type() == "variable_assignment" then
    local value = parent:field("value")[1]
    if value and value:id() == node:id() then
      return parent:field("name")[1]
    end
  end
end

M.of = function(node, text_of)
  local names, order = {}, {}
  local function visit(at)
    for child in at:iter_children() do
      local kind = child:type()
      if kind == "simple_expansion" or kind == "expansion" then
        local variable = child:named_child(0)
        local name = variable and text_of(variable)
        if name and (name == "@" or name == "*" or name:match("^%d+$") and tonumber(name) > 0) then
          if names[name] == nil then
            order[#order + 1] = name
          end
          if not names[name] then
            local assignment = assignment_of(child)
            names[name] = assignment and text_of(assignment) or false
          end
        end
      end
      if child:named() and kind ~= "function_definition" then
        visit(child)
      end
    end
  end
  visit(node)
  table.sort(order, function(a, b)
    local left, right = tonumber(a) or math.huge, tonumber(b) or math.huge
    return left == right and a < b or left < right
  end)
  for index, name in ipairs(order) do
    order[index] = { position = name, label = names[name] or nil }
  end
  return order
end

return M
