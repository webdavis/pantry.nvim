local M = {}

M.of_pinned = function(pinned, cursor_line)
  return vim.tbl_map(function(scope)
    return tostring(cursor_line - scope.line)
  end, pinned)
end

M.of_hidden = function(hidden)
  return hidden > 0 and "+" .. hidden or ""
end

return M
