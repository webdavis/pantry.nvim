local M = {}

local last_line_of = function(node)
  local _, _, row, column = node:range()
  return column == 0 and row or row + 1
end

M.chain = function(node, cursor_line, kind_of)
  local chain = {}
  while node do
    local kind = kind_of(node)
    local line = node:start() + 1
    if kind and line < cursor_line then
      if chain[1] and chain[1].line == line then
        table.remove(chain, 1)
      end
      table.insert(chain, 1, { line = line, last = last_line_of(node), kind = kind })
    end
    node = node:parent()
  end
  return chain
end

return M
