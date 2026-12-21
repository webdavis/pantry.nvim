local bisect = require("pantry.packtools.core.bisect")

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
    for _, row in ipairs(rows) do
      ports.revert(row.plugin, row.to)
      row.restart = true
      ports.session.unfinished = { plugin = row.plugin, doing = "bisecting" }
    end
    return rows
  end

  local answer = function(kind)
    local state = ports.bisect.read()
    local suspects = bisect.narrow(state.suspects, kind)
    ports.bisect.write({ moved = state.moved, suspects = suspects })
    return move(state.moved, bisect.rolled(state.suspects), bisect.rolled(suspects))
  end

  return {
    start = function()
      local moved = ports.last_update.read()
      ports.bisect.write({ moved = moved, suspects = moved })
      return move(moved, {}, bisect.rolled(moved))
    end,
    good = function()
      return answer("good")
    end,
    bad = function()
      return answer("bad")
    end,
  }
end
