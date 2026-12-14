local tally = require("pantry.keytools.core.usage.tally")
local usage = require("pantry.keytools.core.usage.usage")

local M = {}

M.tally = tally.new
M.merged = usage.merged
M.trimmed = usage.trimmed

return M
