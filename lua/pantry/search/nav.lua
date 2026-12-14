local cursor_of = require("pantry.search.cursor")
local order = require("pantry.search.order").position

local M = {}

local step = function(matches, cursor, steps)
  if steps < 0 then
    return vim.list.bisect(matches, cursor, { key = order }) + steps
  end
  return vim.list.bisect(matches, cursor, { key = order, bound = "upper" }) - 1 + steps
end

M.target = function(matches, cursor, steps, wrapscan)
  local index = step(matches, cursor, steps)
  if matches[index] then
    return index
  end
  if wrapscan and #matches > 0 then
    return (index - 1) % #matches + 1, index < 1 and "bottom" or "top"
  end
end

M.pick = function(matches, n)
  if #matches > 0 then
    return math.min(math.max(n, 1), #matches)
  end
end

local land = function(win, match)
  vim.api.nvim_win_call(win, function()
    vim.cmd("normal! m'")
    vim.api.nvim_win_set_cursor(win, { match.row + 1, match.col })
    vim.cmd("normal! zv")
  end)
end

M.go = function(win, matches, steps)
  local index, wrapped = M.target(matches, cursor_of(win), steps, vim.o.wrapscan)
  local match = matches[index]
  if match then
    land(win, match)
  end
  return match, wrapped
end

M.new = function(prepare, wrap)
  local nav = {}

  nav.step = function(steps, opts)
    local win, pattern = vim.api.nvim_get_current_win(), vim.fn.getreg("/")
    if pattern == "" then
      return
    end
    vim.v.hlsearch = 1
    local find = prepare(pattern)
    if not find then
      return
    end
    local buf = vim.api.nvim_win_get_buf(win)
    local landed, wrapped = M.go(win, find(buf, true), steps * (vim.v.searchforward == 1 and 1 or -1))
    if wrapped and opts.wrap_notice ~= false then
      wrap.announce(buf, landed, wrapped)
    end
  end

  nav.jump = function(n)
    local win, pattern = vim.api.nvim_get_current_win(), vim.fn.getreg("/")
    if pattern == "" then
      return vim.notify("No search pattern yet")
    end
    local find = prepare(pattern)
    if not find then
      return
    end
    local matches = find(vim.api.nvim_win_get_buf(win), true)
    local match = matches[M.pick(matches, n)]
    if not match then
      return vim.notify(('No matches for "%s"'):format(pattern))
    end
    vim.v.hlsearch = 1
    land(win, match)
  end

  return nav
end

return M
