local cursor_of = require("pantry.search.cursor")
local order = require("pantry.search.order")

local M = {}

local same = function(a, b)
  return order(a) == order(b)
end

M.direction = function(matches, from, to, travel)
  local first, last = matches[1], matches[#matches]
  if same(from, to) then
    return nil
  end
  if travel == "down" and same(to, first) and order(from) >= order(last) then
    return "top"
  end
  if travel == "up" and same(to, last) and order(from) <= order(first) then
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

M.new = function(cursors)
  local flashes = {}
  local wrap = {}

  wrap.clear = function()
    for timer, clear in pairs(flashes) do
      if not timer:is_closing() then
        timer:close()
      end
      clear()
      flashes[timer] = nil
    end
  end

  wrap.announce = function(buf, match, direction)
    for timer in pairs(flashes) do
      if timer:is_closing() then
        flashes[timer] = nil
      end
    end
    local timer, clear = vim.hl.range(
      buf,
      ns,
      "PantrySearchWrap",
      { match.row, match.col },
      { match.row, match.end_col },
      { timeout = 300 }
    )
    if timer then
      flashes[timer] = clear
    end
    vim.notify(notices[direction], vim.log.levels.WARN)
  end

  wrap.follow = function(win, view, travel)
    local from, to = cursors[win], cursor_of(win)
    cursors[win] = to
    local direction = view and from and M.direction(view.matches, from, to, travel)
    if direction then
      local landed = view.matches[direction == "top" and 1 or #view.matches]
      wrap.announce(vim.api.nvim_win_get_buf(win), landed, direction)
    end
  end

  return wrap
end

return M
