local M = {}

M.open = function(lines, count)
  local open = {}
  for number, line in ipairs(lines or {}) do
    local text = line:match("^%s*%- %[ %] (.+)")
    if text and #open < count then
      table.insert(open, { line = number, text = text })
    end
  end
  return open
end

return M
