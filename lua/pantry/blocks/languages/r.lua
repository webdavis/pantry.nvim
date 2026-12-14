local assigned_value = {
  ["<-"] = "rhs",
  ["<<-"] = "rhs",
  ["="] = "rhs",
  ["->"] = "lhs",
  ["->>"] = "lhs",
}

local function assigned_function(node)
  local operator = node:field("operator")[1]
  local side = operator and assigned_value[operator:type()]
  local value = side and node:field(side)[1]
  while value and value:type() == "parenthesized_expression" do
    value = value:field("body")[1]
  end
  if value and value:type() == "function_definition" then
    return value, node:field(side == "rhs" and "lhs" or "rhs")[1]
  end
end

return {
  binary_operator = function(node)
    local value, name = assigned_function(node)
    if value then
      return "function", nil, nil, name
    end
  end,
  function_definition = function(node)
    local parent = node:parent()
    while parent:type() == "parenthesized_expression" do
      parent = parent:parent()
    end
    local assigned = parent:type() == "binary_operator" and assigned_function(parent)
    return not (assigned and assigned:id() == node:id()) and "function" or nil
  end,
  for_statement = "loop",
  while_statement = "loop",
  repeat_statement = "loop",
  if_statement = "condition",
}
