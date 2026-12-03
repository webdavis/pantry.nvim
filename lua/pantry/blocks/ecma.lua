local function callback_kind(node)
  local parent = node:parent()
  return parent and parent:type() == "arguments" and "block" or "function"
end

return {
  class = "class",
  class_declaration = "class",
  class_static_block = "block",
  arrow_function = callback_kind,
  function_declaration = "function",
  function_expression = callback_kind,
  generator_function = callback_kind,
  generator_function_declaration = "function",
  method_definition = "function",
  if_statement = "condition",
  else_clause = "condition",
  switch_statement = "condition",
  switch_case = "condition",
  switch_default = "condition",
  for_statement = "loop",
  for_in_statement = "loop",
  while_statement = "loop",
  do_statement = "loop",
  try_statement = "block",
  catch_clause = "block",
  finally_clause = "block",
  object = "data",
  array = "data",
}
