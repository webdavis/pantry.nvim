local M = {}

-- Gives a function that says whether a pop-up lies over the top `rows` rows of a float, at the
-- level of that float. The header is one level higher and would hide it. While the cursor is in the
-- float, Neovim draws it over such a pop-up.
M.new = function(editor)
  local frame_of = function(win, place)
    local position = editor.win_get_position(win)
    local border = type(place.border) == "table" and 2 or 0
    return position[1], position[2], place.height + border, place.width + border
  end

  return function(win, rows)
    local own = editor.win_get_config(win)
    if own.relative == "" or win == editor.get_current_win() then
      return false
    end
    local top, left, _, width = frame_of(win, own)
    for _, other in ipairs(editor.windows()) do
      local place = editor.win_get_config(other)
      if other ~= win and place.zindex == own.zindex and not place.hide then
        local other_top, other_left, other_height, other_width = frame_of(other, place)
        local beside = other_left >= left + width or other_left + other_width <= left
        local below = other_top >= top + rows or other_top + other_height <= top
        if not (beside or below) then
          return true
        end
      end
    end
    return false
  end
end

return M
