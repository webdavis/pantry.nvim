local keys = require("pantry.keys")
local git_health = require("pantry.git_health")
local Motions = require("pantry.jumps.motions")
local registry = require("pantry.jumps.core.registry")

local M = {}

local directions = { next = 1, prev = -1 }
local keymaps = keys.new()
local on, needs_git = false, false
local report_health = git_health.new({ health = vim.health, executable = vim.fn.executable })

local map = function(kind, way)
  local jump = function()
    if kind.move then
      return kind.move(directions[way], vim.v.count1)
    end
    require("pantry.cursor").jump(kind.find, directions[way], vim.v.count1)
  end
  keymaps.map(kind.modes, kind.keys[way], jump, { desc = "jumps: " .. kind.desc[way] })
end

local map_both_ways = function(kind, off)
  local mapped = false
  for way in pairs(directions) do
    local lhs = kind.keys[way]
    if lhs and not off[vim.keycode(lhs)] then
      map(kind, way)
      mapped = true
    end
  end
  return mapped
end

M.is_enabled = function()
  return on
end

M.health = function()
  report_health("jumps", on, needs_git and "]f and [f do not skip files that git ignores." or nil)
end

M.disable = function()
  keymaps.unmap()
  on, needs_git = false, false
end

M.setup = function(opts)
  local off = keys.turned_off(opts, "pantry.jumps")
  M.disable()
  local deps = Motions.new()
  for _, kind in ipairs(registry.new(deps)) do
    local mapped = map_both_ways(kind, off)
    needs_git = needs_git or (mapped and kind.move == deps.files)
  end
  on = true
end

return M
