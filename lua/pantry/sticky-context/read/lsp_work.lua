local M = {}

M.new = function()
  local active = {}
  return {
    run = function(start, done)
      if not active then
        return
      end
      local token = {}
      active[token] = true
      local cancel = start(function(...)
        if active and active[token] then
          active[token] = nil
          done(...)
        end
      end)
      if active and active[token] then
        active[token] = cancel or true
      end
    end,
    cancel = function()
      local operations = active
      active = nil
      for _, stop in pairs(operations or {}) do
        if stop ~= true then
          stop()
        end
      end
    end,
  }
end

return M
