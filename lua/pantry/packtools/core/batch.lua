local M = {}

M.new = function(ports)
  local batch = {}

  batch.arm = function(entries)
    ports.moment(function()
      for _, entry in ipairs(entries) do
        ports.loader.load(entry, "late")
      end
    end)
  end

  return batch
end

return M
