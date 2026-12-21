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
  local checking = require("pantry.packtools.core.check").new(ports)
  local bisecting = require("pantry.packtools.core.bisect_actions")(ports)
  return {
    bisect_start = bisecting.start,
    bisect_good = bisecting.good,
    bisect_bad = bisecting.bad,
    bisect_reset = bisecting.reset,
    list = reading.list,
    times = reading.times,
    log = reading.log,
    pending = require("pantry.packtools.core.breaking").pending(ports),
    size = require("pantry.packtools.core.size")(ports),
    unused = require("pantry.packtools.core.unused")(ports),
    config_check = require("pantry.packtools.core.config_check")(ports),
    use_local = function(name, dir)
      local chosen = ports.locals.read()
      chosen[name] = dir
      ports.locals.write(chosen)
      return { { plugin = name, ["local"] = dir, message = "takes effect when Neovim restarts", info = true } }
    end,
    use_remote = function(name)
      local chosen = ports.locals.read()
      chosen[name] = nil
      ports.locals.write(chosen)
      return { { plugin = name, message = "takes effect when Neovim restarts", info = true } }
    end,
    try = require("pantry.packtools.core.try").try(ports),
    keep = require("pantry.packtools.core.try").keep(ports),
    try_clean = require("pantry.packtools.core.try").try_clean(ports),
    updates_count = function()
      return ports.update_check.read().count or 0
    end,
    check = checking,
    update = bisecting.blocked(function(wanted)
      local rows = changing.update(wanted)
      local moved = vim
        .iter(rows)
        :filter(function(row)
          return row.to ~= nil
        end)
        :map(function(row)
          return row.plugin
        end)
        :totable()
      if #moved > 0 then
        table.sort(moved)
        ports.last_update.write(moved)
      end
      for _, row in ipairs(checking(moved)) do
        rows[#rows + 1] = row.message and row or nil
      end
      return rows
    end),
    undo = bisecting.blocked(changing.undo),
    restore = bisecting.blocked(changing.restore),
    clean = bisecting.blocked(changing.clean),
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
