local M = {}

M.new = function()
  local clock, waiting = 0, {}
  return {
    defer = function(callback, delay)
      waiting[callback] = clock + delay
      return function()
        waiting[callback] = nil
      end
    end,
    advance = function(elapsed)
      clock = clock + elapsed
      for callback, due in pairs(waiting) do
        if clock >= due then
          waiting[callback] = nil
          callback()
        end
      end
    end,
  }
end

return M
