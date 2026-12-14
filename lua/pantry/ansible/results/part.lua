local M = {}

M.new = function(deps)
  local part = { options = {}, defaults = {}, actions = {} }
  local enabled, current = false, nil

  deps.runner.listen({
    started = function(run)
      if enabled then
        current = run
        deps.badges.clear()
      end
    end,
    selected = function(run)
      if enabled then
        current = run
        if run.result then
          deps.badges.publish(run)
        else
          deps.badges.clear()
        end
      end
    end,
    finished = function(run)
      if enabled and run == current then
        deps.badges.publish(run)
      end
    end,
  })

  part.validate = function() end

  part.setup = function()
    enabled = true
    deps.badges.start()
  end

  part.disable = function()
    enabled, current = false, nil
    deps.badges.stop()
  end

  part.health = function() end

  return part
end

return M
