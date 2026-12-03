local treesitter = require("pantry.treesitter")
local siblings = require("pantry.jumps.core.siblings")

local M = {}

local named_children = function(parent)
  local children = {}
  for child in parent:iter_children() do
    if child:named() then
      local row, col = child:start()
      children[#children + 1] = { row + 1, col }
    end
  end
  return children
end

local node_on_line = function(root, buf, row)
  local col = vim.api.nvim_buf_get_lines(buf, row - 1, row, false)[1]:find("%S")
  if col then
    return root:named_descendant_for_range(row - 1, col - 1, row - 1, col - 1)
  end
end

M.find = function(buf, cursor, direction, count)
  local root = treesitter.root(buf)
  local node = root and node_on_line(root, buf, cursor[1])
  if node then
    local row, col = node:start()
    local start = { row + 1, col }
    local parent = node:parent()
    while parent do
      local parent_row, parent_col = parent:start()
      local settled, target =
        siblings.at_level(start, { parent_row + 1, parent_col }, named_children(parent), direction, count)
      if settled then
        return target
      end
      parent = parent:parent()
    end
  end
end

return M
