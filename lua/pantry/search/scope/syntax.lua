local treesitter = require("pantry.treesitter")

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

local names = function(captures)
  return vim.tbl_map(function(capture)
    return capture.capture
  end, captures)
end

M.captures = function(ts)
  if ts.get_captures then
    return function(buf, match)
      return names(ts.get_captures(buf, { match.row, match.col }))
    end
  end
  return function(buf, match)
    return names(ts.get_captures_at_pos(buf, match.row, match.col))
  end
end

local captures_at = M.captures(vim.treesitter)

M.keep = function(buf, matches, setting)
  if setting == "all" then
    return matches
  end
  treesitter.root(buf)
  local kept = {}
  for _, match in ipairs(matches) do
    if M.kind(captures_at(buf, match)) == setting then
      table.insert(kept, match)
    end
  end
  return kept
end

local order = { all = "code", code = "comments", comments = "strings", strings = "all" }

M.after = function(setting)
  return order[setting]
end

return M
