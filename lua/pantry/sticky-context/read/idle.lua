local M = {}

local MAX_ANSWERS = 128

M.after_rest = function(defer, callback)
  return defer(callback, 80)
end

M.new = function(deps)
  local windows = {}
  local answers = {}
  local serial, count = 0, 0
  local remember = function(key, value, group, revision)
    if not answers[key] then
      if count == MAX_ANSWERS then
        local oldest, order = nil, serial + 1
        for other, answer in pairs(answers) do
          if answer.order < order then
            oldest, order = other, answer.order
          end
        end
        answers[oldest] = nil
      else
        count = count + 1
      end
    end
    serial = serial + 1
    answers[key] = { value = value, order = serial, group = group, revision = revision }
  end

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
      serial, count = 0, 0
    end,
    get = function(window, key, request, motion, group, revision)
      local previous = windows[window]
      local answer = answers[key]
      if not answer and previous and previous.key == key and (previous.reading or previous.motion == motion) then
        return nil
      end
      forget(window)
      if answer then
        return answer.value
      end
      if group then
        for other, cached in pairs(answers) do
          if cached.group == group and cached.revision ~= revision then
            answers[other] = nil
            count = count - 1
          end
        end
        for other, pending in pairs(windows) do
          if pending.group == group and pending.revision ~= revision then
            forget(other)
          end
        end
      end
      local entry = { key = key, motion = motion, group = group, revision = revision }
      windows[window] = entry
      entry.cancel = M.after_rest(deps.defer, function()
        if windows[window] ~= entry then
          return
        end
        entry.reading = true
        entry.cancel = deps.read(request, function(value)
          if windows[window] ~= entry then
            return
          end
          windows[window] = nil
          remember(key, value, group, revision)
          deps.changed(window)
        end)
      end)
    end,
  }
end

return M
