return {
  section = "section",
  item = "data",
  term = "data",
  raw_blck = "data",
  math = "data",
  content = function(node)
    local opening = node:child(0)
    return opening and opening:type() == "[" and "data" or nil
  end,
  lambda = "function",
  let = function(node)
    local pattern = node:field("pattern")[1]
    return pattern and pattern:type() == "call" and "function" or nil
  end,
  ["for"] = "loop",
  ["while"] = "loop",
  branch = "condition",
}
