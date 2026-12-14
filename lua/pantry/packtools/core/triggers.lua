local M = {}

M.new = function(ports)
  local triggers = {}

  triggers.arm = function(entries)
    for _, entry in ipairs(entries) do
      ports.events.once(entry.when, function()
        ports.loader.load(entry, "event")
      end)
    end
  end

  return triggers
end

return M
