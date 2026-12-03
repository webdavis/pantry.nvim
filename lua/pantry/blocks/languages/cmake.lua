local targets = {
  add_custom_command = true,
  add_custom_target = true,
  add_executable = true,
  add_library = true,
}

return {
  function_def = "function",
  macro_def = "function",
  foreach_loop = "loop",
  while_loop = "loop",
  if_condition = "condition",
  body = function(node)
    local opener = node:prev_named_sibling()
    local node_type = opener and opener:type()
    if node_type == "elseif_command" or node_type == "else_command" then
      return "condition", opener
    end
  end,
  block_def = "block",
  normal_command = function(node, text_of)
    return targets[text_of(node:named_child(0)):lower()] and "function" or nil
  end,
}
