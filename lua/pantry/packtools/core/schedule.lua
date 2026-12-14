local M = {}

M.new = function(ports)
  local schedule = {}

  schedule.arm = function(split)
    for _, entry in ipairs(split.events) do
      ports.events.once(entry.when, function(trigger)
        ports.loader.load(entry, "event", trigger)
      end)
    end
    ports.moment(function()
      for _, entry in ipairs(split.late) do
        ports.loader.load(entry, "late")
      end
    end)
  end

  return schedule
end

return M
