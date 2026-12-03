local expression_with_else = function(kind)
  return function(node, _, include_alternative)
    if include_alternative then
      for child in node:iter_children() do
        if not child:named() and child:type() == "else" then
          return kind, nil, child
        end
      end
    end
    return kind
  end
end

return {
  function_declaration = "function",
  test_declaration = "function",
  if_expression = expression_with_else("condition"),
  if_statement = "condition",
  else_clause = "condition",
  switch_expression = "condition",
  switch_case = "condition",
  for_expression = expression_with_else("loop"),
  for_statement = "loop",
  while_expression = expression_with_else("loop"),
  while_statement = "loop",
  defer_statement = "block",
  errdefer_statement = "block",
  catch_expression = "block",
  struct_declaration = "data",
  enum_declaration = "data",
  union_declaration = "data",
  opaque_declaration = "data",
  error_set_declaration = "data",
  struct_initializer = "data",
  anonymous_struct_initializer = "data",
}
