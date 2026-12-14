local prefixes = require("pantry.keytools.core.menu.prefixes")
local reader = require("pantry.keytools.core.menu.reader")

local M = {}

M.reader = reader.new
M.prefixes = prefixes.of

return M
