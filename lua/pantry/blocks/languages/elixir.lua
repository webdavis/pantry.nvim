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
  receive = "condition",
  ["for"] = "loop",
  try = "block",
}

local BRANCH_CALLS = { case = true, cond = true, receive = true }
local BRANCH_PARTS = { else_block = true, after_block = true, catch_block = true, rescue_block = true }

local function call_name(node, text_of)
  local target = node and node:type() == "call" and node:field("target")[1]
  return target and target:type() == "identifier" and text_of(target)
end

return {
  anonymous_function = "function",
  call = function(node, text_of)
    return kinds[call_name(node, text_of)]
  end,
  stab_clause = function(node, text_of)
    local parent = node:parent()
    local kind = parent:type()
    if kind == "do_block" and BRANCH_CALLS[call_name(parent:parent(), text_of)] or BRANCH_PARTS[kind] then
      return "condition"
    end
  end,
  else_block = "condition",
  after_block = "block",
  catch_block = "block",
  rescue_block = "block",
  list = "data",
  bitstring = "data",
  map = "data",
  tuple = "data",
  unary_operator = function(node, text_of)
    local name = call_name(node:field("operand")[1], text_of)
    return (name == "callback" or name == "macrocallback") and "function" or nil
  end,
}
