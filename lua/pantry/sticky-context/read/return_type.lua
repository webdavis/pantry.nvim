local M = {}

local FIELDS = { rust = "return_type", go = "result", zig = "type" }

local swift_result = function(node)
  local arrow = false
  for child, field in node:iter_children() do
    if child:type() == "->" then
      arrow = true
    elseif arrow and field == "name" then
      return child
    end
  end
end

M.of = function(node, language, text_of)
  local field = FIELDS[language]
  local result = field and node:field(field)[1] or language == "swift" and swift_result(node)
  if result and result:end_() > node:start() then
    return (text_of(result):gsub("%s+", " "))
  end
end

return M
