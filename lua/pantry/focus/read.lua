local scope = require("pantry.focus.scope")

local M = {}

M.window = function(win, buf)
  local row = vim.api.nvim_win_get_cursor(win)[1] - 1
  local ok, parser = pcall(vim.treesitter.get_parser, buf)
  if not ok or not parser then
    return scope.paragraph(vim.api.nvim_buf_get_lines(buf, 0, -1, false), row)
  end

  parser:parse()
  local line = vim.api.nvim_buf_get_lines(buf, row, row + 1, false)[1]
  local indent = scope.indent(line)
  local node = parser:named_node_for_range({ row, indent, row, indent })
  local ancestors = {}
  while node do
    ancestors[#ancestors + 1] = { node:range() }
    node = node:parent()
  end
  return scope.tree(ancestors, row, line, indent, vim.api.nvim_buf_line_count(buf) - 1)
end

return M
