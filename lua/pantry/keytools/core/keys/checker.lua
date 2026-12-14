local builtin = require("pantry.keytools.core.keys.checks.builtin")
local builtin_keys = require("pantry.keytools.core.keys.builtin_keys")
local free = require("pantry.keytools.core.keys.checks.free")
local health = require("pantry.keytools.core.keys.health")
local key_table = require("pantry.keytools.core.keys.key_table")
local owner = require("pantry.keytools.core.keys.owner")
local report = require("pantry.keytools.core.keys.report")
local sequence = require("pantry.keytools.core.keys.sequence")
local sets = require("pantry.keytools.core.keys.sets")
local undescribed = require("pantry.keytools.core.keys.checks.undescribed")
local wait = require("pantry.keytools.core.keys.checks.wait")

local M = {}

M.new = function(ports)
  local checker = {}
  local snapshot, builtins

  local allowed = function(allow)
    local typed = {}
    for _, written in ipairs(allow) do
      typed[ports.typed(written)] = true
    end
    return typed
  end

  checker.start = function(options)
    local existing = ports.read(options.modes)
    snapshot = key_table.new(existing)
    if options.record then
      ports.record(sets.of(existing))
    end
  end

  checker.stop = function()
    snapshot = nil
  end

  checker.findings = function(options, buffer)
    builtins = builtins or builtin_keys.read(ports.index_lines())
    return report.all({
      now = key_table.new(ports.read(options.modes, buffer)),
      earlier = snapshot,
      modes = options.modes,
      buffer = buffer,
      checks = { builtin.new(builtins, ports.roots().runtime), undescribed, wait },
      sets = options.record and ports.recorded() or nil,
      allowed = allowed(options.allow),
    })
  end

  checker.owned = function(modes, buffer)
    return owner.named(ports.read(modes, buffer), ports.roots())
  end

  checker.free = function(mode, prefix, buffer)
    local keys = key_table.new(ports.read({ mode }, buffer))
    return free.keys(keys, mode, sequence.split(prefix), free.candidates, buffer)
  end

  checker.health = function(writer, options, found)
    health.write(writer, report.names(options.record), found)
  end

  return checker
end

return M
