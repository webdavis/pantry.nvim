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

M.is = function(buf, match, setting)
  return setting == "all" or M.kind(captures_at(buf, match)) == setting
end

local waiting = {}

M.ready = function(buf, on_ready)
  local highlighter = vim.treesitter.highlighter.active[buf]
  if not highlighter or highlighter.tree:is_valid(true) then
    return true
  end
  if not waiting[buf] then
    waiting[buf] = true
    highlighter.tree:parse(false, function()
      waiting[buf] = nil
      vim.schedule(on_ready)
    end)
  end
  return false
end

M.keep = function(buf, matches, setting, spent)
  if setting == "all" then
    return matches
  end
  local kept = {}
  for index, match in ipairs(matches) do
    if M.is(buf, match, setting) then
      table.insert(kept, match)
    end
    local next_match = matches[index + 1]
    if spent and index % 100 == 0 and next_match and spent() then
      kept.scanned = next_match.row
      return kept
    end
  end
  return kept
end

local order = { all = "code", code = "comments", comments = "strings", strings = "all" }

M.after = function(setting)
  return order[setting]
end

return M
