local M = {}

M.landing = function(view, cursor)
  local match = view and view.matches and view.matches[view.place.current]
  if match and match.row == cursor.row and match.col <= cursor.col then
    if cursor.col == match.col or cursor.col < match.end_col then
      return match
    end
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

M.new = function()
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
    if match then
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
    end
    vim.notify(notices[direction], vim.log.levels.WARN)
  end

  return wrap
end

return M
