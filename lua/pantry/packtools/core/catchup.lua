local M = {}

M.new = function(ports)
  local catchup = {}

  catchup.around = function(load)
    local before = {}
    for _, group in ipairs(ports.groups()) do
      before[group] = true
    end
    load()
    for _, group in ipairs(ports.groups()) do
      if not before[group] then
        for _, buffer in ipairs(ports.buffers()) do
          ports.replay(group, buffer)
        end
      end
    end
  end

  return catchup
end

return M
