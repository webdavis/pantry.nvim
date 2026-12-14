local M = {}

local SCROLL = { ["<C-D>"] = 1, ["<C-U>"] = -1 }
local MOVE = { ["<C-N>"] = 1, ["<C-P>"] = -1 }
local LAST_CHARACTER = "[%z\1-\127\194-\244][\128-\191]*$"

local text_of = function(key)
  return key == "<Space>" and " " or key == "<lt>" and "<" or not key:match("^<.+>$") and key or nil
end

M.new = function()
  local view = { page = 0 }

  local filtering = function(key)
    if key == "<Esc>" or key == "<BS>" and view.filter == "" then
      view.filter = nil
    elseif key == "<BS>" then
      view.filter = view.filter:gsub(LAST_CHARACTER, "")
    elseif text_of(key) then
      view.filter = view.filter .. text_of(key)
    else
      return
    end
    view.page, view.selected = 0, nil
  end

  view.press = function(key, entry)
    if MOVE[key] and (view.filter or not entry) then
      view.selected = math.max(1, (view.selected or 0) + MOVE[key])
      return true
    end
    if view.filter and not SCROLL[key] then
      filtering(key)
      return true
    end
    if entry then
      return false
    end
    if key == "/" then
      view.filter, view.page = "", 0
      return true
    end
    if not SCROLL[key] then
      return false
    end
    view.page = math.max(0, view.page + SCROLL[key])
    return true
  end

  return view
end

return M
