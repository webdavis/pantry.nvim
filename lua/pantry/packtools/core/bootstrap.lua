local worked = require("pantry.packtools.core.worked")

local M = {}

local row_of = function(build)
  if build.state == "failed" then
    return { plugin = build.plugin, build = build.output, message = "its build step failed" }
  end
  return { plugin = build.plugin, build = build.state }
end

local ran_in = function(ports)
  local ran = {}
  for _, build in ipairs(ports.builds.rows()) do
    ran[build.plugin] = true
  end
  return ran
end

M.due = function(ports, building)
  ports.settle(ports.builds.busy)
  building.due(ran_in(ports))
  ports.settle(ports.builds.busy)
  local rows = {}
  for _, build in ipairs(ports.builds.rows()) do
    rows[#rows + 1] = row_of(build)
  end
  return rows, worked(rows)
end

M.new = function(ports, changing, reading, building)
  return function()
    local rows = changing.restore()
    ports.settle(ports.builds.busy)
    local ran = ran_in(ports)
    if #building.due(ran) > 0 then
      ports.settle(ports.builds.busy)
    end
    for _, row in ipairs(reading.list()) do
      if row.state == "missing" then
        rows[#rows + 1] = { plugin = row.name, message = "is not installed" }
      end
    end
    for _, build in ipairs(ports.builds.rows()) do
      rows[#rows + 1] = row_of(build)
    end
    return rows, worked(rows)
  end
end

return M
