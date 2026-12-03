local SIGNATURES = {
  function_signature = true,
  method_signature = true,
  getter_signature = true,
  setter_signature = true,
}

local function_body = function(node)
  local sibling = node:prev_named_sibling()
  while sibling and (sibling:type() == "comment" or sibling:type() == "documentation_comment") do
    sibling = sibling:prev_named_sibling()
  end
  return "function", sibling and SIGNATURES[sibling:type()] and sibling or nil
end

local catch_body = function(node)
  local parent = node:parent()
  if not parent or parent:type() ~= "try_statement" then
    return nil
  end
  local opener
  local sibling = node:prev_sibling()
  while sibling do
    local node_type = sibling:type()
    if node_type == "block" or node_type == "try" then
      break
    end
    if node_type == "on" or node_type == "catch_clause" then
      opener = sibling
    end
    sibling = sibling:prev_sibling()
  end
  return opener and "condition" or nil, opener
end

return {
  class_definition = "class",
  enum_declaration = "class",
  mixin_declaration = "class",
  extension_declaration = "class",
  extension_type_declaration = "class",
  function_body = function_body,
  function_expression = "function",
  for_statement = "loop",
  while_statement = "loop",
  do_statement = "loop",
  if_statement = "condition",
  switch_statement = "condition",
  switch_statement_case = "condition",
  switch_statement_default = "condition",
  switch_expression = "condition",
  switch_expression_case = "condition",
  try_statement = "condition",
  block = catch_body,
  finally_clause = "condition",
  list_literal = "data",
  set_or_map_literal = "data",
}
