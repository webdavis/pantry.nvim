local cache = require("pantry.search.cache")

local M = {}

local before = function(a, b)
  return a.row < b.row or a.row == b.row and a.col < b.col
end

local same = function(a, b)
  return a.row == b.row and a.col == b.col
end

M.direction = function(matches, from, to, travel)
  local first, last = matches[1], matches[#matches]
  if same(from, to) then
    return nil
  end
  if travel == "down" and same(to, first) and not before(from, last) then
    return "top"
  end
  if travel == "up" and same(to, last) and not before(first, from) then
    return "bottom"
  end
end

local with_n = { n = true, ["\r"] = true }
local against_n = { N = true }
local always = { ["*"] = "down", ["#"] = "up" }

M.travel = function(key, forward)
  if with_n[key] then
    return forward and "down" or "up"
  end
  if against_n[key] then
    return forward and "up" or "down"
  end
  return always[key]
end

local notices = {
  top = "Search hit the bottom and continued at the top",
  bottom = "Search hit the top and continued at the bottom",
}

local ns = vim.api.nvim_create_namespace("pantry.search.wrap")

M.announce = function(buf, match, direction)
  vim.notify(notices[direction], vim.log.levels.WARN)
  vim.hl.range(buf, ns, "PantrySearchWrap", { match.row, match.col }, { match.row, match.end_col }, { timeout = 300 })
end

local cursors = cache.win()

M.follow = function(win, view, travel)
  local cursor = vim.api.nvim_win_get_cursor(win)
  local from, to = cursors[win], { row = cursor[1] - 1, col = cursor[2] }
  cursors[win] = to
  local direction = view and from and M.direction(view.matches, from, to, travel)
  if direction then
    local landed = view.matches[direction == "top" and 1 or #view.matches]
    M.announce(vim.api.nvim_win_get_buf(win), landed, direction)
  end
end

return M
