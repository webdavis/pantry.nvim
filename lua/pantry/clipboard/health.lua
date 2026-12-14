local M = {}

M.new = function(deps)
  local health = deps.health
  return function(enabled)
    health.start("clipboard")
    if not enabled then
      health.ok("clipboard is set up and off")
      return
    end
    health.ok("clipboard is on")
    if deps.has("clipboard") == 1 then
      health.ok("a clipboard provider is set")
    else
      health.warn("no clipboard provider, so every copy warns and copies nothing. See :h clipboard")
    end
  end
end

return M
