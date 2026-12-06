local M = {}

M.is_header = function(line)
  return line:find("^%s*#") or line:find("^%s*$") or line:find("^%-%-%-%s*$") or line:find("^%-%-%-%s+#")
end

M.read = function(lines, catalog)
  local problems
  for lnum, line in ipairs(lines) do
    local type_text = line:match("^%s*#%s*yamlect:%s*(.-)%s*$")
    if type_text then
      local name, message = catalog:find(type_text)
      if name then
        return name, problems
      end
      problems = problems or {}
      problems[#problems + 1] = { lnum = lnum, message = message }
    elseif not M.is_header(line) then
      break
    end
  end
  return nil, problems
end

return M
