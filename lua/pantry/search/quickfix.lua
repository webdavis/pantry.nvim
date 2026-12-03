local M = {}

M.items = function(groups)
  local items = {}
  for _, group in ipairs(groups) do
    for _, match in ipairs(group.matches) do
      table.insert(items, {
        bufnr = group.buf,
        lnum = match.row + 1,
        col = match.col + 1,
        end_lnum = match.row + 1,
        end_col = match.end_col + 1,
        text = group.lines[match.row + 1],
      })
    end
  end
  return items
end

M.fill = function(title, groups)
  vim.fn.setqflist({}, " ", { title = title, items = M.items(groups) })
  vim.cmd("botright copen")
end

return M
