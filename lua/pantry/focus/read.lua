local scope = require("pantry.focus.core.scope")
local treesitter = require("pantry.treesitter")

local M = {}

M.window = function(win, buf)
  local row = vim.api.nvim_win_get_cursor(win)[1] - 1
  local ok, parser = pcall(vim.treesitter.get_parser, buf)
  if not ok or not parser then
    return scope.paragraph(vim.api.nvim_buf_get_lines(buf, 0, -1, false), row)
  end

  local line, indent
  local ancestors = treesitter.ancestor_ranges(parser, function()
    line = vim.api.nvim_buf_get_lines(buf, row, row + 1, false)[1]
    indent = scope.indent(line)
    return row, indent
  end, true)
  return scope.tree(ancestors, row, line, indent, vim.api.nvim_buf_line_count(buf) - 1)
end

return M
