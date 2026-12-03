return {
  class_statement = "class",
  package_statement = "class",
  subroutine_declaration_statement = "function",
  method_declaration_statement = "function",
  anonymous_subroutine_expression = "function",
  for_statement = "loop",
  cstyle_for_statement = "loop",
  loop_statement = "loop",
  postfix_loop_expression = function(node)
    local body = node:named_child(0)
    return body and body:type() == "do_expression" and "loop" or nil
  end,
  conditional_statement = "condition",
  elsif = "condition",
  ["else"] = "condition",
  try_statement = "block",
  phaser_statement = "block",
  class_phaser_statement = "block",
  defer_statement = "block",
  eval_expression = function(node)
    for child in node:iter_children() do
      if child:type() == "block" then
        return "block"
      end
    end
  end,
  block_statement = "block",
  anonymous_hash_expression = "data",
  anonymous_array_expression = "data",
}
