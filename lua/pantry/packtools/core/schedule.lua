local M = {}

M.new = function(ports)
  local schedule, stopped = {}, false

  schedule.stop = function()
    stopped = true
  end

  schedule.arm = function(split)
    for _, entry in ipairs(split.events) do
      ports.events.once(entry.when, function(trigger)
        ports.loader.load(entry, "event", trigger)
      end)
    end
    local from
    from = function(at, turn)
      local entry = split.late[at]
      if entry and not stopped then
        ports.loader.load(entry, "late")
        turn(function()
          from(at + 1, turn)
        end)
      end
    end
    ports.moment(function(turn)
      from(1, turn)
    end)
  end

  return schedule
end

return M
