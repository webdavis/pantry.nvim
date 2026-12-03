local M = {}

M.text = function(view)
  return (" %d / %d "):format(view.place.current, #view.matches)
end

return M
