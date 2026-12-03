local kinds = {
  def = "function",
  defp = "function",
  defmacro = "function",
  defmacrop = "function",
  defmodule = "class",
  defprotocol = "class",
  defimpl = "class",
  ["if"] = "condition",
  unless = "condition",
  case = "condition",
  cond = "condition",
  with = "condition",
  ["for"] = "loop",
}

local function call_name(node, text_of)
  local target = node and node:type() == "call" and node:field("target")[1]
  return target and target:type() == "identifier" and text_of(target)
end

return {
  call = function(node, text_of)
    return kinds[call_name(node, text_of)]
  end,
  unary_operator = function(node, text_of)
    local name = call_name(node:field("operand")[1], text_of)
    return (name == "callback" or name == "macrocallback") and "function" or nil
  end,
}
