local M = {}

M.new = function(clock, ms)
  return function()
    local stop = clock() + ms * 1e6
    return function()
      return clock() > stop
    end
  end
end

return M
