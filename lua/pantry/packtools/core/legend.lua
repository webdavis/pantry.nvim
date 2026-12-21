local M = {}

M.lines = function(items, width)
  local lines, line = {}, ""
  for _, item in ipairs(items) do
    local label = item[1] .. " " .. item[2]
    if line ~= "" and #line + 3 + #label > width then
      lines[#lines + 1], line = line, ""
    end
    line = line == "" and label or line .. "   " .. label
  end
  lines[#lines + 1] = line
  return lines
end

return M
