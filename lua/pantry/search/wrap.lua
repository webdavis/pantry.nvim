local cursor_of = require("pantry.search.cursor")
local order = require("pantry.search.order").position
local target = require("pantry.search.nav").target

local M = {}

local same = function(a, b)
  return order(a) == order(b)
end

M.direction = function(matches, from, to, travel, count)
  count = count or 1
  if not travel or (count <= 1 and same(from, to)) then
    return nil
  end
  local steps = count * (travel == "down" and 1 or -1)
  local index, direction = target(matches, from, steps, true)
  local landed = direction and matches[index]
  if landed and same(to, landed) then
    return direction, landed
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

  wrap.follow = function(win, view, travel, count, origin)
    local from, to = origin or cursors[win], cursor_of(win)
    cursors[win] = to
    if view and from then
      local direction, landed = M.direction(view.matches, from, to, travel, count)
      if direction then
        wrap.announce(vim.api.nvim_win_get_buf(win), landed, direction)
      end
    end
  end

  return wrap
end

return M
