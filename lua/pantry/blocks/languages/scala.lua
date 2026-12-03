return {
  package_clause = "class",
  package_object = "class",
  class_definition = "class",
  trait_definition = "class",
  object_definition = "class",
  enum_definition = "class",
  extension_definition = "class",
  given_definition = "class",
  function_definition = "function",
  function_declaration = "function",
  lambda_expression = "function",
  for_expression = "loop",
  while_expression = "loop",
  do_while_expression = "loop",
  if_expression = "condition",
  match_expression = "condition",
  case_clause = "condition",
  try_expression = "condition",
  catch_clause = "condition",
  finally_clause = "condition",
  val_definition = function(node)
    local first, _, last, column = node:range()
    return (column == 0 and last - 1 or last) > first and "block" or nil
  end,
}
