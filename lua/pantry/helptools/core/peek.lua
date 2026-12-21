local M = {}

-- `col` is 0-based, as the cursor gives it.
M.link_at = function(line, col)
  for from, tag, to in line:gmatch("()|([^|%s]+)|()") do
    if col + 1 >= from and col + 1 < to then
      return tag
    end
  end
end

M.excerpt = function(lines, tag, height)
  local mark = "*" .. tag .. "*"
  for number, line in ipairs(lines) do
    if line:find(mark, 1, true) then
      return vim.list_slice(lines, number, number + height - 1)
    end
  end
  return {}
end

return M
