local M = {}

M.chain = function(node, cursor_line, kinds)
  local chain = {}
  while node do
    local kind = kinds[node:type()]
    if kind and node:start() + 1 < cursor_line then
      table.insert(chain, 1, { line = node:start() + 1, kind = kind })
    end
    node = node:parent()
  end
  return chain
end

return M
