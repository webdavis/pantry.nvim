local failures_text = require("pantry.ansible.results.present.failures")
local results = require("pantry.ansible.results.core.results")

local M = {}

M.new = function(deps)
  local part = { options = {}, defaults = {}, actions = {} }
  local enabled, current = false, nil
  local lists = {}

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
      if not enabled then
        return
      end
      if run == current then
        deps.badges.publish(run)
      end
      local failures = results.failures(results.collect(run))
      if #failures > 0 then
        lists[run.id] = deps.quickfix.add(failures_text.title(run), failures_text.items(failures))
      end
    end,
  })

  part.actions.failures = {
    desc = "List the failed tasks of the run in the quickfix window",
    run = function()
      if not (current and lists[current.id] and deps.quickfix.show(lists[current.id])) then
        deps.notify(failures_text.none(current), vim.log.levels.WARN)
      end
    end,
  }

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
    enabled, current, lists = false, nil, {}
    deps.badges.stop()
  end

  part.health = function() end

  return part
end

return M
