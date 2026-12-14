local builds = require("pantry.packtools.core.builds")
local commands = require("pantry.packtools.core.commands")
local catchup = require("pantry.packtools.core.catchup")
local key_maps = require("pantry.packtools.core.key_maps")
local list = require("pantry.packtools.core.list")
local loader = require("pantry.packtools.core.loader")
local plan = require("pantry.packtools.core.plan")
local records = require("pantry.packtools.core.records")
local schedule = require("pantry.packtools.core.schedule")
local wakeup = require("pantry.packtools.core.wakeup")

local M = {}

M.new = function(ports)
  local loading = {}
  local entries, problems, early, standing, armed = {}, {}, {}, {}, nil
  local unmap_keys = function() end
  loading.records = records.new()
  local caught = catchup.new(ports.autocmds)
  local loads = loader.new({
    packadd = function(entry, trigger, why)
      if early[entry.name] then
        return
      end
      commands.remove(standing[entry.name], ports.commands.remove)
      caught.around(entry, function()
        ports.packadd(entry, why)
      end, trigger)
    end,
    clock = ports.clock,
    notice = ports.notice.problem,
    records = loading.records,
  })
  loading.builds = builds.new({
    later = ports.later,
    run = ports.build,
    succeeded = ports.succeeded,
    notice = ports.notice.problem,
    progress = ports.notice.progress,
    load = function(entry)
      loads.load(entry, "build")
    end,
  })

  local wake = function(listed)
    local listing = function()
      return ports.listing(listed)
    end
    ports.searcher.add(wakeup.new({ loader = loads, listing = listing }, listed).find)
  end

  loading.stop = function()
    ports.searcher.remove()
    ports.events.clear()
    ports.moment.stop()
    if armed then
      armed.stop()
    end
    ports.changes.stop()
    unmap_keys()
    for _, stand_ins in pairs(standing) do
      commands.remove(stand_ins, ports.commands.remove)
    end
    entries, standing = {}, {}
  end

  loading.start = function(plugins)
    loading.stop()
    entries, problems = list.check(plugins)
    if loading.builds.watch(entries) then
      ports.changes.listen(loading.builds.changed, loading.builds.busy)
    end
    early = ports.on_path(entries)
    local fresh = vim.tbl_filter(function(entry)
      return not early[entry.name]
    end, entries)
    vim.list_extend(problems, ports.pack.add(fresh))
    ports.notice.problems(problems)
    for _, entry in ipairs(fresh) do
      local ok, wrong = pcall(ports.detect, entry)
      if not ok then
        ports.notice.problem({ plugin = entry.name, field = "ftdetect", message = tostring(wrong) })
      end
    end
    local split = plan.split(entries)
    for _, entry in ipairs(split.startup) do
      loads.load(entry, "startup")
    end
    wake(entries)
    unmap_keys = key_maps.arm(entries, loads, ports)
    armed = schedule.new({ loader = loads, events = ports.events, moment = ports.moment.arm })
    armed.arm(split)
    local taken
    standing, taken = commands.arm(entries, {
      early = early,
      notice = ports.notice.problem,
      loader = loads,
      events = ports.events,
      packadd = ports.packadd,
      commands = ports.commands,
    })
    if #taken > 0 then
      vim.list_extend(problems, taken)
      ports.notice.problems(taken)
    end
  end

  loading.entries = function()
    return entries
  end

  loading.problems = function()
    return problems
  end

  loading.load = function(name)
    for _, entry in ipairs(entries) do
      if entry.name == name then
        return loads.load(entry, "asked")
      end
    end
    ports.notice.problem({ plugin = name, field = "load", message = "is not in the plugin list" })
  end

  return loading
end

return M
