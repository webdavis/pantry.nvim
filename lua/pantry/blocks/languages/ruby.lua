local body_kind = function(node)
  return node:parent():type() ~= "lambda" and "block" or nil
end

return {
  class = "class",
  module = "class",
  singleton_class = "class",
  method = "function",
  singleton_method = "function",
  lambda = "function",
  ["if"] = "condition",
  elsif = "condition",
  ["else"] = "condition",
  unless = "condition",
  case = "condition",
  when = "condition",
  case_match = "condition",
  in_clause = "condition",
  ["while"] = "loop",
  ["until"] = "loop",
  ["for"] = "loop",
  do_block = body_kind,
  block = body_kind,
  begin = "block",
  rescue = "block",
  ensure = "block",
  begin_block = "block",
  end_block = "block",
  array = "data",
  hash = "data",
}
