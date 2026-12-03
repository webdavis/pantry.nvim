local M = {}

M.new = function(deps)
  local windows = {}
  return {
    get = function(window, key, request, motion)
      local previous = windows[window]
      if previous and previous.key == key then
        if previous.ready then
          return previous.value
        end
        if not previous.cancel or previous.motion == motion then
          return nil
        end
      end
      if previous and previous.cancel then
        previous.cancel()
      end
      local entry = { key = key, motion = motion }
      windows[window] = entry
      entry.cancel = deps.defer(function()
        entry.cancel = nil
        deps.read(request, function(value)
          if windows[window] ~= entry then
            return
          end
          entry.ready, entry.value = true, value
          deps.changed(window)
        end)
      end, 80)
    end,
  }
end

return M
