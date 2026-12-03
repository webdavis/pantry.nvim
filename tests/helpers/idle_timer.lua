local M = {}

M.new = function()
  local clock, waiting = 0, {}
  local ready = {}
  local queue = function(elapsed)
    clock = clock + elapsed
    for callback, due in pairs(waiting) do
      if clock >= due then
        waiting[callback] = nil
        ready[#ready + 1] = callback
      end
    end
  end
  local flush = function()
    local callbacks = ready
    ready = {}
    for _, callback in ipairs(callbacks) do
      callback()
    end
  end
  return {
    defer = function(callback, delay)
      waiting[callback] = clock + delay
      return function()
        waiting[callback] = nil
      end
    end,
    queue = queue,
    flush = flush,
    advance = function(elapsed)
      queue(elapsed)
      flush()
    end,
  }
end

return M
