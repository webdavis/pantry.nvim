local cursor = require("pantry.cursor")
local keys = require("pantry.keys")
local levels = require("pantry.jumps.levels")

local M = {}

local directions = { next = 1, prev = -1 }
local owned = {}
local on = false

local map = function(kind, way)
  local jump = function()
    if kind.move then
      return kind.move(directions[way], vim.v.count1)
    end
    cursor.jump(kind.find, directions[way], vim.v.count1)
  end
  keys.map(owned, kind.modes, kind.keys[way], jump, { desc = "jumps: " .. kind.desc[way] })
end

local map_both_ways = function(kind, off)
  for way in pairs(directions) do
    local lhs = kind.keys[way]
    if lhs and not off[vim.keycode(lhs)] then
      map(kind, way)
    end
  end
end

M.is_enabled = function()
  return on
end

M.disable = function()
  keys.unmap(owned)
  owned = {}
  levels.forget()
  on = false
end

M.setup = function(opts)
  local off = keys.turned_off(opts, "pantry.jumps")
  M.disable()
  for _, kind in ipairs(require("pantry.jumps.registry")) do
    map_both_ways(kind, off)
  end
  on = true
end

return M
