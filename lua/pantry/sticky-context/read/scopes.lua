local M = {}

M.chain = function(node, cursor_line, kinds)
  local chain = {}
  while node do
    local kind = kinds[node:type()]
    local line = node:start() + 1
    if kind and line < cursor_line then
      if chain[1] and chain[1].line == line then
        table.remove(chain, 1)
      end
      table.insert(chain, 1, { line = line, kind = kind })
    end
    node = node:parent()
  end
  return chain
end

return M
