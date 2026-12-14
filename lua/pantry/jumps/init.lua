local cursor = require("pantry.cursor")
local keys = require("pantry.keys")
local blocks = require("pantry.blocks")
local git_health = require("pantry.git_health")
local conflicts = require("pantry.jumps.conflicts")
local context = require("pantry.jumps.context")
local files = require("pantry.jumps.files")
local paragraphs = require("pantry.jumps.paragraphs")
local returns = require("pantry.jumps.returns")
local siblings = require("pantry.jumps.siblings")
local levels = require("pantry.jumps.levels")
local diagnostics = require("pantry.jumps.diagnostics")
local textobjects = require("pantry.jumps.textobjects")
local textobject_plugin = require("pantry.jumps.textobject_plugin")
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
    cursor.jump(kind.find, directions[way], vim.v.count1)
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
  local motions = registry.new({
    levels = levels.new({ ranges = blocks.ranges, paragraph = paragraphs.move, jump = cursor.jump_to_row }),
    conflicts = conflicts.find,
    context = context.find,
    files = files.move,
    paragraphs = paragraphs.move,
    returns = returns.find,
    siblings = siblings.find,
    diagnostics = diagnostics.new(vim.diagnostic, vim.fn.has("nvim-0.13") == 0),
    textobjects = textobjects.new(textobject_plugin.load),
  })
  for _, kind in ipairs(motions) do
    local mapped = map_both_ways(kind, off)
    needs_git = needs_git or (mapped and kind.move == files.move)
  end
  on = true
end

return M
