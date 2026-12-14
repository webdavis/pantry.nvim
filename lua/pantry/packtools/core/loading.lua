local builds = require("pantry.packtools.core.builds")
local catchup = require("pantry.packtools.core.catchup")
local keys = require("pantry.packtools.core.keys")
local list = require("pantry.packtools.core.list")
local loader = require("pantry.packtools.core.loader")
local plan = require("pantry.packtools.core.plan")
local records = require("pantry.packtools.core.records")
local schedule = require("pantry.packtools.core.schedule")
local wakeup = require("pantry.packtools.core.wakeup")

local M = {}

M.new = function(ports)
  local loading = {}
  local entries, problems, early, mapped = {}, {}, {}, {}
  loading.records = records.new()
  local caught = catchup.new(ports.autocmds)
  local loads = loader.new({
    packadd = function(entry, trigger, why)
      if early[entry.name] then
        return
      end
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
    ports.changes.stop()
    for _, mapping in ipairs(mapped) do
      ports.unmap(mapping)
    end
    entries, mapped = {}, {}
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
    for _, entry in ipairs(entries) do
      for _, key in ipairs(entry.keys or {}) do
        local mapping = keys.mapping(key, {
          load = function()
            loads.load(entry, "key")
          end,
          loaded = function()
            return loads.loaded(entry)
          end,
          deferred = function(run)
            return ports.deferred(entry.name, run)
          end,
          pending = ports.pending,
        })
        ports.map(mapping)
        mapped[#mapped + 1] = mapping
      end
    end
    schedule.new({ loader = loads, events = ports.events, moment = ports.moment.arm }).arm(split)
    for _, entry in ipairs(entries) do
      if entry.cmds then
        ports.events.once({ event = "CmdUndefined", pattern = entry.cmds }, function()
          if loads.loaded(entry) and not early[entry.name] then
            return ports.packadd(entry, "files")
          end
          loads.load(entry, "command")
        end)
      end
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
