return {
  type_spec = "class",
  function_declaration = "function",
  func_literal = "function",
  method_declaration = "function",
  method_elem = "function",
  for_statement = "loop",
  if_statement = "condition",
  block = function(node)
    local parent = node:parent()
    return parent:type() == "if_statement" and node == parent:field("alternative")[1] and "condition" or nil
  end,
  expression_switch_statement = "condition",
  type_switch_statement = "condition",
  select_statement = "condition",
  expression_case = "condition",
  type_case = "condition",
  communication_case = "condition",
  default_case = "condition",
  composite_literal = "data",
  literal_value = function(node)
    return node:parent():type() ~= "composite_literal" and "data" or nil
  end,
}
