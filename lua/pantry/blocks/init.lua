local Kinds = require("pantry.blocks.kinds")
local scopes = require("pantry.blocks.scopes")
local treesitter = require("pantry.treesitter")

local M = {}

local kinds = Kinds.new({
  text_of = vim.treesitter.get_node_text,
  list = function(language)
    local found, list = pcall(require, "pantry.blocks.languages." .. language)
    return found and list or nil
  end,
  folds = function(language)
    return vim.treesitter.query.get(language, "folds")
  end,
})

M.tree = function(buf)
  local parser = treesitter.parser(buf)
  if not parser then
    return nil
  end
  local root = parser:parse()[1]:root()
  local language = parser:lang()
  return root, kinds.at(language, root, buf), language
end

M.parse = function(text, language)
  local root = vim.treesitter.get_string_parser(text, language):parse()[1]:root()
  return root, kinds.at(language, root, text)
end

M.find_function = function(text, language, ...)
  local root, kind_of = M.parse(text, language)
  return scopes.find_function(root, kind_of, ...)
end

M.ranges = function(buf)
  local root, kind_of = M.tree(buf)
  if not root then
    return nil
  end
  return scopes.all(root, kind_of)
end

M.chain = function(buf, cursor, with_path)
  local parser = treesitter.parser(buf)
  if not parser then
    return {}
  end
  local row = cursor[1] - 1
  local root = parser:parse({ row, row + 1 })[1]:root()
  local language = parser:lang()
  local node = vim.treesitter.get_node({ bufnr = buf, pos = { row, cursor[2] }, lang = language })
  local data = language == "json" or language == "yaml"
  return scopes.chain(node, kinds.at(language, root, buf, row), buf, with_path and data, row, cursor[2])
end

return M
