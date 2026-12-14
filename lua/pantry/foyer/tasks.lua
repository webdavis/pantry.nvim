local M = {}

M.open = function(lines)
  local open = {}
  for number, line in ipairs(lines or {}) do
    local text = line:match("^%s*[-*+] %[ %] (.+)") or line:match("^%s*%d+%. %[ %] (.+)")
    if text then
      table.insert(open, { line = number, text = text })
    end
  end
  return open
end

return M
