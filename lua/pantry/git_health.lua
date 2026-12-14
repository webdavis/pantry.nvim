local M = {}

M.new = function(deps)
  local health = deps.health
  return function(name, enabled, loss)
    health.start(name)
    if not enabled then
      health.ok(name .. " is set up and off")
      return
    end
    health.ok(name .. " is on")
    if not loss then
      return
    end
    if deps.executable("git") == 1 then
      health.ok("git is installed")
    else
      health.warn("git is not installed. " .. loss)
    end
  end
end

return M
