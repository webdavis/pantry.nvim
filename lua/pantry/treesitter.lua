local M = {}

local LANGUAGES = { ps1 = "powershell", tex = "latex", plaintex = "latex" }

M.language = function(filetype)
  return LANGUAGES[filetype] or vim.treesitter.language.get_lang(filetype)
end

M.parser = function(buf)
  return vim.treesitter.get_parser(buf, M.language(vim.bo[buf].filetype), { error = false })
end

M.root = function(buf)
  local ok, parser = pcall(vim.treesitter.get_parser, buf)
  if ok and parser then
    return parser:parse()[1]:root(), parser:lang()
  end
end

M.node_at = function(buf, pos)
  local parser = vim.treesitter.get_parser(buf, nil, { error = false })
  if not parser then
    return nil, false
  end
  parser:parse()
  return vim.treesitter.get_node({ bufnr = buf, pos = pos }), true
end

M.ancestor_ranges = function(parser, read_position, include_root)
  parser:parse()
  local row, col = read_position()
  local node = parser:named_node_for_range({ row, col, row, col })
  local ranges = {}
  while node do
    local parent = node:parent()
    if parent or include_root then
      ranges[#ranges + 1] = { node:range() }
    end
    node = parent
  end
  return ranges
end

M.captures = function(buf, query_for, capture)
  local root, lang = M.root(buf)
  local query = root and query_for(lang)
  local nodes = {}
  if query then
    for id, node in query:iter_captures(root, buf) do
      if query.captures[id] == capture then
        table.insert(nodes, node)
      end
    end
  end
  return nodes
end

M.start_rows = function(nodes)
  return vim.tbl_map(function(node)
    return node:start() + 1
  end, nodes)
end

return M
