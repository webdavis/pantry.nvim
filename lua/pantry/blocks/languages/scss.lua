return {
  rule_set = "class",
  at_rule = "class",
  media_statement = "condition",
  supports_statement = "condition",
  at_root_statement = "class",
  placeholder = "class",
  keyframes_statement = "class",
  keyframe_block = "class",
  mixin_statement = "function",
  function_statement = "function",
  include_statement = function(node)
    local body = node:named_child(node:named_child_count() - 1)
    return body and body:type() == "block" and "block" or nil
  end,
  if_statement = "condition",
  if_clause = "condition",
  else_if_clause = "condition",
  else_clause = "condition",
  each_statement = "loop",
  for_statement = "loop",
  while_statement = "loop",
}
