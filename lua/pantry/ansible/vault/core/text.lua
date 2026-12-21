local M = {}

M.label = function(first_line)
  local fields = first_line:match("^%$ANSIBLE_VAULT;%d+%.%d+;(.-)%s*$")
  if not fields then
    return nil
  end
  return fields:match("^[^;]*;(.+)$") or "default"
end

M.split = function(text)
  local eol = text:sub(-1) == "\n"
  local lines = vim.split(eol and text:sub(1, -2) or text, "\n", { plain = true })
  return lines, eol
end

M.join = function(lines, eol)
  return table.concat(lines, "\n") .. (eol and "\n" or "")
end

return M
