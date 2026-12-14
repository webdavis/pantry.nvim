local M = {}

local SCROLL = { ["<C-D>"] = 1, ["<C-U>"] = -1 }

M.new = function()
  local view = { page = 0 }

  view.press = function(key, entry)
    if entry or not SCROLL[key] then
      return false
    end
    view.page = math.max(0, view.page + SCROLL[key])
    return true
  end

  return view
end

return M
