local scope = require("pantry.focus.core.scope")
local treesitter = require("pantry.treesitter")

local M = {}

M.place = function(win, buf)
  local row = vim.api.nvim_win_get_cursor(win)[1]
  return ("%d %d %s"):format(vim.api.nvim_buf_get_changedtick(buf), row, vim.bo[buf].filetype)
end

local without_comment = function(parser, row, line)
  local col = #(line:match("^.*%S") or "")
  local node = parser:named_node_for_range({ row, math.max(col - 1, 0), row, col })
  local code = line
  while node and node:type():find("comment") do
    local first, first_col = node:start()
    code = first == row and line:sub(1, first_col) or code
    node = node:parent()
  end
  return code
end

local CHUNK = 64

local line_reader = function(buf)
  local chunks = {}
  return function(row)
    local index = math.floor(row / CHUNK)
    if row >= 0 and not chunks[index] then
      chunks[index] = vim.api.nvim_buf_get_lines(buf, index * CHUNK, (index + 1) * CHUNK, false)
    end
    return chunks[index] and chunks[index][row % CHUNK + 1]
  end
end

M.window = function(win, buf)
  local row = vim.api.nvim_win_get_cursor(win)[1] - 1
  local ok, parser = pcall(vim.treesitter.get_parser, buf)
  if not ok or not parser then
    return scope.paragraph(line_reader(buf), row, vim.api.nvim_buf_line_count(buf) - 1)
  end

  local line, indent
  local ancestors = treesitter.ancestor_ranges(parser, function()
    line = vim.api.nvim_buf_get_lines(buf, row, row + 1, false)[1]
    indent = scope.indent(line)
    return row, indent
  end, true)
  return scope.tree(ancestors, row, without_comment(parser, row, line), indent, vim.api.nvim_buf_line_count(buf) - 1)
end

return M
