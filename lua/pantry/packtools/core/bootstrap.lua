local M = {}

local row_of = function(build)
  if build.state == "failed" then
    return { plugin = build.plugin, build = build.output, message = "its build step failed" }
  end
  return { plugin = build.plugin, build = build.state }
end

M.new = function(ports, changing, reading)
  return function()
    local rows = changing.restore()
    ports.settle(ports.builds.busy)
    for _, row in ipairs(reading.list()) do
      if row.state == "missing" then
        rows[#rows + 1] = { plugin = row.name, message = "is not installed" }
      end
    end
    for _, build in ipairs(ports.builds.rows()) do
      rows[#rows + 1] = row_of(build)
    end
    local ok = not vim.iter(rows):any(function(row)
      return row.message ~= nil
    end)
    return rows, ok
  end
end

return M
