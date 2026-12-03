local M = {}

local FALLBACK_KIND = "block"

local from_list = function(list)
  return function(node)
    return list[node:type()]
  end
end

local from_folds = function(folds, root, source, row)
  local folded = {}
  for id, node in folds:iter_captures(root, source, row, row + 1) do
    if folds.captures[id] == "fold" then
      folded[node:id()] = true
    end
  end
  return function(node)
    return folded[node:id()] and FALLBACK_KIND or nil
  end
end

M.new = function(sources)
  local kinds = {}

  kinds.at = function(language, root, source, row)
    local list = sources.list(language)
    if list then
      return from_list(list)
    end
    return from_folds(sources.folds(language), root, source, row)
  end

  return kinds
end

return M
