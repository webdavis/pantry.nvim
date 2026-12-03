local M = {}

M.kind = function(captures)
  for _, capture in ipairs(captures) do
    if vim.startswith(capture, "comment") then
      return "comments"
    end
    if vim.startswith(capture, "string") then
      return "strings"
    end
  end
  return "code"
end

local captures_at = function(buf, match)
  return vim.tbl_map(function(capture)
    return capture.capture
  end, vim.treesitter.get_captures_at_pos(buf, match.row, match.col))
end

M.keep = function(buf, matches, setting)
  if setting == "all" then
    return matches
  end
  local parser = vim.treesitter.get_parser(buf, nil, { error = false })
  if parser then
    parser:parse()
  end
  return vim.tbl_filter(function(match)
    return M.kind(captures_at(buf, match)) == setting
  end, matches)
end

local order = { all = "code", code = "comments", comments = "strings", strings = "all" }

M.after = function(setting)
  return order[setting]
end

return M
