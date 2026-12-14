local builtin_keys = require("pantry.keytools.core.keys.builtin_keys")
local checker = require("pantry.keytools.core.keys.checker")
local key_table = require("pantry.keytools.core.keys.key_table")
local menu_records = require("pantry.keytools.core.keys.menu_records")
local sequence = require("pantry.keytools.core.keys.sequence")

local M = {}

M.table = key_table.new
M.split = sequence.split
M.builtins = builtin_keys.read
M.checker = checker.new
M.menu_records = menu_records.reader

return M
