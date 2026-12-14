local builtin_keys = require("pantry.keytools.core.keys.builtin_keys")
local checker = require("pantry.keytools.core.keys.checker")
local key_table = require("pantry.keytools.core.keys.key_table")
local owner = require("pantry.keytools.core.keys.owner")
local sequence = require("pantry.keytools.core.keys.sequence")

local M = {}

M.table = key_table.new
M.split = sequence.split
M.builtins = builtin_keys.read
M.named = owner.named
M.checker = checker.new

return M
