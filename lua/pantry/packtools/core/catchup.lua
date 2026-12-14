local M = {}

M.new = function(ports)
  local catchup = {}

  local skips = function(trigger, buffer)
    return trigger ~= nil and trigger.event ~= "FileType" and trigger.buf == buffer
  end

  catchup.around = function(load, trigger)
    local before = {}
    for _, group in ipairs(ports.groups()) do
      before[group] = true
    end
    load()
    for _, group in ipairs(ports.groups()) do
      if not before[group] then
        for _, buffer in ipairs(ports.buffers()) do
          if not skips(trigger, buffer) then
            ports.replay(group, buffer)
          end
        end
      end
    end
  end

  return catchup
end

return M
