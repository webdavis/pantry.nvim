local bootstrap = require("pantry.packtools.core.bootstrap")
local changes = require("pantry.packtools.core.changes")
local health = require("pantry.packtools.core.health")
local plugins = require("pantry.packtools.core.plugins")
local rebuild = require("pantry.packtools.core.rebuild")
local report = require("pantry.packtools.core.report")

local M = {}

M.new = function(ports)
  local installed = plugins.new(ports)
  local reading = report.new(ports, installed)
  local changing = changes.new(ports, installed)
  local building = rebuild.new(ports, installed)
  return {
    list = reading.list,
    times = reading.times,
    log = reading.log,
    pending = require("pantry.packtools.core.breaking").pending(ports),
    check = require("pantry.packtools.core.check").new(ports),
    update = changing.update,
    undo = changing.undo,
    restore = changing.restore,
    clean = changing.clean,
    health = health.new(ports, reading, installed).health,
    builds = building.builds,
    build = building.build,
    bootstrap = bootstrap.new(ports, changing, reading, building),
    build_due = function()
      return bootstrap.due(ports, building)
    end,
  }
end

return M
