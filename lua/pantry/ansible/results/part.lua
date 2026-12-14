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
  part.attach = function(buf, keymaps)
    local fallback = deps.fallback(buf, "K")
    keymaps.map("n", "K", function()
      local entry = current and deps.badges.entry(buf, deps.cursor_line())
      if entry then
        deps.card.open(current, entry)
      else
        fallback()
      end
    end, { buffer = buf, desc = "ansible: results of the task under the cursor" })
  end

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
