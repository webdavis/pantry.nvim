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

M.table = key_table.new
M.split = sequence.split
M.builtins = builtin_keys.read
M.named = owner.named
M.first_sets = sets.of
M.check_names = report.names
M.write_health = health.write
M.report = report.all

M.checks = function(builtins, runtime)
  return { builtin.new(builtins, runtime), undescribed, wait }
end

M.free = function(keys, mode, prefix, buffer)
  return free.keys(keys, mode, sequence.split(prefix), free.candidates, buffer)
end

return M
