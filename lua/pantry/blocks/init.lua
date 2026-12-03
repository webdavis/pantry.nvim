local Kinds = require("pantry.blocks.kinds")
local scopes = require("pantry.blocks.scopes")

local M = {}

local kinds = Kinds.new({
  list = function(language)
    local found, list = pcall(require, "pantry.blocks.languages." .. language)
    return found and list or nil
  end,
  folds = function(language)
    return vim.treesitter.query.get(language, "folds")
  end,
})

M.ranges = function(buf)
  local parser = vim.treesitter.get_parser(buf, nil, { error = false })
  if not parser then
    return {}
  end
  local root = parser:parse()[1]:root()
  return scopes.all(root, kinds.at(parser:lang(), root, buf))
end

M.chain = function(buf, cursor, through_cursor_line)
  local parser = vim.treesitter.get_parser(buf, nil, { error = false })
  if not parser then
    return {}
  end
  local row = cursor[1] - 1
  local root = parser:parse({ row, row + 1 })[1]:root()
  local node = vim.treesitter.get_node({ bufnr = buf, pos = { row, cursor[2] } })
  local below = through_cursor_line and cursor[1] + 1 or cursor[1]
  return scopes.chain(node, below, kinds.at(parser:lang(), root, buf, row), buf)
end

return M
