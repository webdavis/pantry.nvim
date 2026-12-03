local M = {}

M.text = function(index, place, forward)
  if index <= place.before then
    return ("↑ %d%s"):format(place.before - index + 1, forward and "N" or "n")
  end
  if index > place.upto then
    return ("↓ %d%s"):format(index - place.upto, forward and "n" or "N")
  end
end

return M
