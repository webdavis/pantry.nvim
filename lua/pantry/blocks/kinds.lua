local M = {}

local FALLBACK_KIND = "block"

local from_list = function(list)
  return function(node)
    return list[node:type()]
  end
end

local from_folds = function(folds, root, source, row)
  local folded = {}
  for id, node in folds:iter_captures(root, source, row, row and row + 1) do
    if folds.captures[id] == "fold" then
      folded[node:id()] = true
    end
  end
  return function(node)
    return folded[node:id()] and FALLBACK_KIND or nil
  end
end

local spans_lines = function(node)
  local first, _, last = node:range()
  return node:named() and last > first and FALLBACK_KIND or nil
end

M.new = function(sources)
  local kinds = {}

  kinds.at = function(language, root, source, row)
    local list = sources.list(language)
    if list then
      return from_list(list)
    end
    local folds = sources.folds(language)
    if folds then
      return from_folds(folds, root, source, row)
    end
    return spans_lines
  end

  return kinds
end

return M
