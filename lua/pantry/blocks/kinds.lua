local M = {}

local FALLBACK_KIND = "block"
local from_list = function(list, source, get_text)
  local text_of = function(node)
    return get_text(node, source)
  end
  return function(node, include_alternative)
    if not node:named() then
      return nil
    end
    local kind = list[node:type()]
    if type(kind) == "function" then
      return kind(node, text_of, include_alternative)
    end
    return kind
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
      return from_list(list, source, sources.text_of)
    end
    local folds = sources.folds(language)
    return folds and from_folds(folds, root, source, row) or spans_lines
  end

  return kinds
end

return M
