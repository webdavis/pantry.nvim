local order = require("pantry.search.order")

return function(matches, cursor)
  if #matches == 0 then
    return nil
  end
  local upto = vim.list.bisect(matches, cursor, { key = order, bound = "upper" }) - 1
  local before = vim.list.bisect(matches, cursor, { key = order }) - 1
  return { current = upto, before = before, upto = upto }
end
