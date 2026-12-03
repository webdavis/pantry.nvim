local M = {}

M.new = function(options)
  local users, ours
  local limit = {}

  -- Past its limit Neovim counts again on every jump, so a higher 'maxsearchcount' would only slow those searches down.
  limit.raise = function(total)
    local current = options.maxsearchcount
    if total > current and total <= 9999 then
      if current ~= ours then
        users = current
      end
      ours = total
      options.maxsearchcount = total
    end
  end

  limit.restore = function()
    if users and options.maxsearchcount == ours then
      options.maxsearchcount = users
    end
    users, ours = nil, nil
  end

  return limit
end

return M
