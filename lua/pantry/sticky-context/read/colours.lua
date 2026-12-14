local treesitter = require("pantry.treesitter")

local M = {}

M.of_line = function(buf, line)
  local parser = treesitter.parser(buf)
  local spans = {}
  if not parser then
    return spans
  end
  local row = line - 1
  parser:parse({ row, row + 1 })
  parser:for_each_tree(function(tree, language_tree)
    local language = language_tree:lang()
    local query = vim.treesitter.query.get(language, "highlights")
    if not query then
      return
    end
    for id, node in query:iter_captures(tree:root(), buf, row, row + 1) do
      local start_row, from, end_row, to = node:range()
      if start_row == row and end_row == row then
        spans[#spans + 1] = { from = from, to = to, group = "@" .. query.captures[id] .. "." .. language }
      end
    end
  end)
  return spans
end

return M
