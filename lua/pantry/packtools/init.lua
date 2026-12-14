local batch = require("pantry.packtools.core.batch")
local catchup = require("pantry.packtools.core.catchup")
local config = require("pantry.packtools.config")
local events = require("pantry.packtools.adapters.events")
local files = require("pantry.packtools.adapters.files")
local list = require("pantry.packtools.core.list")
local loader = require("pantry.packtools.core.loader")
local moment = require("pantry.packtools.adapters.moment")
local notice = require("pantry.packtools.adapters.notice")
local pack = require("pantry.packtools.adapters.pack")
local packadd = require("pantry.packtools.adapters.packadd")
local plan = require("pantry.packtools.core.plan")
local records = require("pantry.packtools.core.records")
local replay = require("pantry.packtools.adapters.replay")
local searcher = require("pantry.packtools.adapters.searcher")
local triggers = require("pantry.packtools.core.triggers")
local wakeup = require("pantry.packtools.core.wakeup")

local M = {}

local enabled = false
local listed, found = {}, {}
local kept = records.new()
local caught = catchup.new({ groups = replay.groups, buffers = replay.buffers, replay = replay.replay })
local loads = loader.new({
  packadd = function(entry)
    caught.around(function()
      packadd.load(entry)
    end)
  end,
  clock = vim.uv.hrtime,
  notice = notice.problem,
  records = kept,
})

local stop = function()
  searcher.remove()
  events.clear()
  moment.stop()
end

M.setup = function(opts)
  local options = config.resolve(opts)
  stop()
  local entries, problems = list.check(options.plugins or {})
  listed, found = entries, problems
  notice.problems(problems)
  pack.new(vim.pack, notice.problem).add(entries)
  local split = plan.split(entries)
  for _, entry in ipairs(split.startup) do
    loads.load(entry, "startup")
  end
  local listing = function()
    return files.listing(entries)
  end
  searcher.add(wakeup.new({ loader = loads, listing = listing }, entries).find)
  triggers.new({ loader = loads, events = events }).arm(split.events)
  batch.new({ loader = loads, moment = moment.arm }).arm(split.late)
  enabled = true
end

M.disable = function()
  stop()
  enabled = false
end

M.actions = function()
  return require("pantry.packtools.core.actions").new({
    pack = vim.pack,
    records = kept,
    entries = function()
      return listed
    end,
    problems = function()
      return found
    end,
    log = function()
      local log = require("pantry.packtools.adapters.log")
      return log.lines(log.path())
    end,
  })
end

M.json = function(name)
  local cli = require("pantry.packtools.adapters.cli")
  cli.exit(cli.print(M.actions(), name, cli.stdout))
end

M.is_enabled = function()
  return enabled
end

return M
