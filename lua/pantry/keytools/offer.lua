local timing = require("pantry.keytools.timing")

local M = {}

M.new = function(ports)
  return function(mode, keys, rows)
    if ports.replaying() then
      return nil
    end
    if timing.of(mode, keys, ports.leader()) == "pause" then
      return ports.show_after(ports.pause, rows)
    end
    if ports.waiting() then
      return nil
    end
    if ports.settle > 0 then
      return ports.show_after(ports.settle, rows)
    end
    ports.show(rows)
  end
end

return M
