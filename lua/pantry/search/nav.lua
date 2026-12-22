local cursor_of = require("pantry.search.cursor")
local order = require("pantry.search.order").position

local M = {}

M.seek = function(next_hit, from, backward, wrapscan, allows, edges)
  local at, inclusive, wrapped = from, false, nil
  local start = order(from)
  while true do
    local hit = next_hit(at, backward, inclusive)
    if not hit then
      if not wrapscan or wrapped then
        return nil
      end
      wrapped = backward and "bottom" or "top"
      at, inclusive = backward and edges.last or edges.first, true
    else
      local past = order(hit)
      if wrapped and (backward and past < start or not backward and past > start) then
        return nil
      end
      if allows(hit) then
        return hit, wrapped
      end
      if wrapped and past == start then
        return nil
      end
      at, inclusive = hit, false
    end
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

local searcher = function(pattern)
  return function(from, backward, inclusive)
    vim.api.nvim_win_set_cursor(0, { from.row + 1, from.col })
    local flags = (backward and "b" or "") .. (inclusive and "c" or "") .. "W"
    local start = vim.fn.searchpos(pattern, flags)
    if start[1] == 0 then
      return nil
    end
    local stop = vim.fn.searchpos(pattern, "cenW")
    local line = vim.fn.getline(stop[1])
    local end_col = stop[1] == start[1] and stop[2] + vim.str_utf_end(line, stop[2]) or #line
    return { row = start[1] - 1, col = start[2] - 1, end_col = end_col }
  end
end

local edges_of = function(buf)
  local last = vim.api.nvim_buf_line_count(buf)
  local length = #vim.api.nvim_buf_get_lines(buf, last - 1, last, false)[1]
  return { first = { row = 0, col = 0 }, last = { row = last - 1, col = length } }
end

M.go = function(win, pattern, steps, allows)
  local buf = vim.api.nvim_win_get_buf(win)
  -- Older Neovims return only the first value of nvim_win_call, so the wrap is kept out here.
  local match, wrapped = nil, nil
  vim.api.nvim_win_call(win, function()
    local view = vim.fn.winsaveview()
    local next_hit, edges = searcher(pattern), edges_of(buf)
    local from = cursor_of(win)
    for _ = 1, math.abs(steps) do
      local hit, lap = M.seek(next_hit, from, steps < 0, vim.o.wrapscan, allows, edges)
      if not hit then
        match = nil
        break
      end
      match, from, wrapped = hit, hit, wrapped or lap
    end
    vim.fn.winrestview(view)
    if match then
      land(win, match)
    end
  end)
  return match, wrapped
end

M.new = function(prepare, wrap, scope)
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
    if not scope.ready(buf, function()
      nav.step(steps, opts)
    end) then
      return
    end
    local allows = function(match)
      return scope.allows(buf, match)
    end
    local landed, wrapped = M.go(win, pattern, steps * (vim.v.searchforward == 1 and 1 or -1), allows)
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
