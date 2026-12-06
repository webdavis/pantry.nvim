local M = {}

local function location(item)
  local source = item.source
  if item.lnum then
    return source .. " line " .. item.lnum
  end
  if item.index then
    return source .. " rule " .. item.index .. (item.field and "." .. item.field or "")
  end
  if item.rule then
    return source .. (type(item.rule) == "number" and " rule " or ": ") .. item.rule
  end
  return source
end

M.format = function(decision, schema)
  if not decision then
    return "yamlect did not name this buffer."
  end
  local lines = {
    ("yamlect: %s (%s)"):format(decision.type, decision.filetype),
    "Source: " .. location(decision),
    "Root: " .. (decision.root or "none"),
  }
  if schema then
    lines[#lines + 1] = "Schema: " .. schema
  end
  for _, problem in ipairs(decision.problems) do
    lines[#lines + 1] = location(problem) .. ": " .. problem.message
  end
  return table.concat(lines, "\n")
end

return M
