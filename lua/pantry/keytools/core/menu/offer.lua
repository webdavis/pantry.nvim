local timing = require("pantry.keytools.core.menu.timing")

local M = {}

M.new = function(ports)
  return function(mode, keys, rows, name, view)
    if ports.replaying() then
      return nil
    end
    if not view.sticky and timing.of(mode, keys, ports.leader()) == "pause" then
      return ports.show_after(ports.pause, rows, keys, name, view, mode)
    end
    if ports.waiting() then
      return nil
    end
    if ports.settle > 0 then
      return ports.show_after(ports.settle, rows, keys, name, view, mode)
    end
    ports.show(rows, keys, name, view, mode)
  end
end

return M
