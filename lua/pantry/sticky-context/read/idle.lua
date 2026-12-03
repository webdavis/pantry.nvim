local M = {}

M.new = function(deps)
  local windows = {}
  local answers = {}
  return {
    get = function(window, key, request, motion)
      local previous = windows[window]
      local answer = answers[key]
      if not answer and previous and previous.key == key and (not previous.cancel or previous.motion == motion) then
        return nil
      end
      if previous and previous.cancel then
        previous.cancel()
      end
      if answer then
        windows[window] = nil
        return answer[1]
      end
      local entry = { key = key, motion = motion }
      windows[window] = entry
      entry.cancel = deps.defer(function()
        entry.cancel = nil
        deps.read(request, function(value)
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
