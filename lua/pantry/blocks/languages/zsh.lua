local group_body_of = {
  function_definition = true,
  terse_for_statement = true,
  c_style_for_statement = true,
}

local standalone_group = function(node)
  return not group_body_of[node:parent():type()] and "block" or nil
end

return {
  function_definition = "function",
  for_statement = "loop",
  terse_for_statement = "loop",
  c_style_for_statement = "loop",
  while_statement = "loop",
  repeat_statement = "loop",
  select_statement = "loop",
  if_statement = "condition",
  elif_clause = "condition",
  else_clause = "condition",
  case_statement = "condition",
  case_item = "condition",
  compound_statement = standalone_group,
  subshell = standalone_group,
  always_clause = "block",
  array = "data",
  heredoc_redirect = "data",
}
