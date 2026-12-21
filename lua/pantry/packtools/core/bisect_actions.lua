local bisect = require("pantry.packtools.core.bisect")
local waiting = require("pantry.packtools.core.waiting")

local settled = function(session, run)
  return function()
    return waiting(session) or run()
  end
end

return function(ports)
  local records = function(moved)
    local all = ports.updates.read()
    local picked = {}
    for _, name in ipairs(moved) do
      picked[name] = all[name]
    end
    return picked
  end

  local move = function(moved, held_before, held_after)
    local rows = bisect.moves(records(moved), held_before, held_after)
    for index, row in ipairs(rows) do
      local ok, failure = pcall(ports.revert, row.plugin, row.to)
      if ok then
        row.restart = true
        ports.session.unfinished = { plugin = row.plugin, doing = "bisecting" }
      else
        rows[index] = { plugin = row.plugin, message = tostring(failure) }
      end
    end
    return rows
  end

  local answer = function(state, kind)
    local suspects = bisect.narrow(state.suspects, kind)
    local rows = move(state.moved, bisect.rolled(state.suspects), bisect.rolled(suspects))
    if #suspects > 1 then
      ports.bisect.write({ moved = state.moved, suspects = suspects })
      return rows
    end
    ports.bisect.write({})
    if #suspects == 0 then
      local message = "none of the last update's plugins brought the problem"
      return vim.list_extend({ { plugin = "all plugins", message = message } }, rows)
    end
    local culprit = records(suspects)[suspects[1]]
    local message = "this update brought the problem; kept at its old revision"
    return vim.list_extend({ { plugin = suspects[1], from = culprit.from, to = culprit.to, message = message } }, rows)
  end

  local running = function()
    return ports.bisect.read().moved
      and { { plugin = "all plugins", message = "a bisect is running; finish it with bisect_reset" } }
  end

  local ongoing = function(run)
    return settled(ports.session, function()
      local state = ports.bisect.read()
      if not state.moved then
        return { { plugin = "all plugins", message = "no bisect is running; start one with bisect_start" } }
      end
      return run(state)
    end)
  end

  return {
    blocked = function(run)
      return function(...)
        return running() or run(...)
      end
    end,
    start = settled(ports.session, function()
      if running() then
        return running()
      end
      local moved = ports.last_update.read()
      if #moved == 0 then
        return { { plugin = "all plugins", message = "no update to bisect" } }
      end
      ports.bisect.write({ moved = moved, suspects = moved })
      return move(moved, {}, bisect.rolled(moved))
    end),
    reset = ongoing(function(state)
      ports.bisect.write({})
      return move(state.moved, bisect.rolled(state.suspects), {})
    end),
    good = ongoing(function(state)
      return answer(state, "good")
    end),
    bad = ongoing(function(state)
      return answer(state, "bad")
    end),
  }
end
