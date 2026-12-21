local group_of = function(value)
  return value:match('^"') and "String"
    or value:match("^%-?%d") and "Number"
    or (value == "true" or value == "false") and "Boolean"
    or value == "function" and "Function"
    or value:match("^{") and "Structure"
    or value == "nil" and "Constant"
    or nil
end

-- Columns are 0-based byte offsets, as extmarks take them.
return function(lines)
  local marks = {}
  for number, line in ipairs(lines) do
    local from, value = line:match("^%s*[%w_.]+%s+= ()(.+)$")
    local group = value and group_of(value)
    if group then
      marks[#marks + 1] = { line = number, from = from - 1, to = #line, group = group }
    end
  end
  return marks
end
