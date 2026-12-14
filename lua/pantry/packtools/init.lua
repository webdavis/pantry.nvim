local config = require("pantry.packtools.config")
local events = require("pantry.packtools.adapters.events")
local files = require("pantry.packtools.adapters.files")
local keymap = require("pantry.packtools.adapters.keymap").new("require('pantry.packtools')._after_key")
local loading = require("pantry.packtools.core.loading")
local moment = require("pantry.packtools.adapters.moment")
local notice = require("pantry.packtools.adapters.notice").new()
local pack = require("pantry.packtools.adapters.pack")
local packadd = require("pantry.packtools.adapters.packadd")
local replay = require("pantry.packtools.adapters.replay")
local searcher = require("pantry.packtools.adapters.searcher")

local M = {}

local enabled = false
M._after_key = keymap.run

local jar = loading.new({
  notice = notice,
  pack = pack.new(vim.pack),
  packadd = packadd.load,
  detect = packadd.detect,
  autocmds = replay,
  clock = vim.uv.hrtime,
  searcher = searcher.new(),
  events = events,
  moment = moment,
  listing = files.listing,
  on_path = files.on_path,
  map = keymap.map,
  unmap = keymap.unmap,
  deferred = keymap.deferred,
  pending = keymap.pending,
  changes = {
    listen = function(on, busy)
      require("pantry.packtools.adapters.changes").listen(on, busy)
    end,
    stop = function()
      local changes = package.loaded["pantry.packtools.adapters.changes"]
      if changes then
        changes.stop()
      end
    end,
  },
  later = function(run)
    require("pantry.packtools.adapters.build").after_init(run)
  end,
  build = function(...)
    require("pantry.packtools.adapters.build").run(...)
  end,
  succeeded = function(...)
    require("pantry.packtools.adapters.built").succeeded(...)
  end,
})

M.setup = function(opts)
  local options = config.resolve(opts)
  jar.start(options.plugins or {})
  enabled = true
end

M.disable = function()
  jar.stop()
  enabled = false
end

M.load = jar.load

M.actions = function()
  return require("pantry.packtools.core.actions").new({
    pack = vim.pack,
    heads = require("pantry.packtools.adapters.heads"),
    records = jar.records,
    entries = jar.entries,
    problems = jar.problems,
    builds = jar.builds,
    settle = function(busy)
      while busy() do
        vim.wait(60000, function()
          return not busy()
        end)
      end
    end,
    exists = files.exists,
    succeeded = require("pantry.packtools.adapters.built").read,
    lock = require("pantry.packtools.adapters.lock"),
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
