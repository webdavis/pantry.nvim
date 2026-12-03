local M = {}

M.text = function(view)
  if view.notice then
    return " " .. view.notice .. " "
  end
  return (" %d / %d "):format(view.place.current, #view.matches)
end

return M
