local M = {}

M.new = function(deps)
  local windows = {}
  local answers = {}
  local forget = function(window)
    local entry = windows[window]
    windows[window] = nil
    if entry and entry.cancel then
      entry.cancel()
    end
  end

  return {
    forget = forget,
    clear = function()
      for window in pairs(windows) do
        forget(window)
      end
      answers = {}
    end,
    get = function(window, key, request, motion)
      local previous = windows[window]
      local answer = answers[key]
      if not answer and previous and previous.key == key and (previous.reading or previous.motion == motion) then
        return nil
      end
      forget(window)
      if answer then
        return answer[1]
      end
      local entry = { key = key, motion = motion }
      windows[window] = entry
      entry.cancel = deps.defer(function()
        if windows[window] ~= entry then
          return
        end
        entry.reading = true
        entry.cancel = deps.read(request, function(value)
          if windows[window] ~= entry then
            return
          end
          windows[window] = nil
          answers[key] = { value }
          deps.changed(window)
        end)
      end, 80)
    end,
  }
end

return M
