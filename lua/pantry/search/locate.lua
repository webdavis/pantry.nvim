local order = require("pantry.search.order").position

local reaches = function(match, cursor)
  return match and match.row == cursor.row and cursor.col <= match.end_col
end

return function(matches, cursor, typing)
  if #matches == 0 then
    return nil
  end
  local upto = vim.list.bisect(matches, cursor, { key = order, bound = "upper" }) - 1
  local before = vim.list.bisect(matches, cursor, { key = order }) - 1
  -- While a search is typed, Neovim rests the cursor after the end of the match it would go to.
  if typing and reaches(matches[upto], cursor) then
    before = upto - 1
  end
  return { current = upto, before = before, upto = upto }
end
