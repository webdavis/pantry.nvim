return function(node)
  local parent = node:parent()
  if not parent or (parent:type() ~= "if_statement" and parent:type() ~= "if_expression") then
    return nil
  end
  local alternative = parent:field("alternative")[1]
  return node == alternative and "condition" or nil
end
