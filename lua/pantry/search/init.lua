local cache = require("pantry.search.cache")
local complete = require("pantry.search.complete")
local follow = require("pantry.search.follow")
local highlights = require("pantry.search.highlights")
local limit = require("pantry.search.limit")
local list = require("pantry.search.list")
local map = require("pantry.search.map")
local nav = require("pantry.search.nav")
local options = require("pantry.search.options")
local provider = require("pantry.search.provider")
local refresh = require("pantry.search.refresh")
local scope = require("pantry.search.scope")
local status = require("pantry.search.status")
local view = require("pantry.search.view")

local M = {}

local config = {}
local kept = {}
local on = false
local refresh_queued = false

local refresh_soon = function()
  if refresh_queued then
    return
  end
  refresh_queued = true
  vim.schedule(function()
    refresh_queued = false
    if on then
      refresh(config)
    end
  end)
end

local pieces = { position = true, badge = true, hints = true, numbers = true, folds = true, map = true }

---@param piece "position"|"badge"|"hints"|"numbers"|"folds"|"map"
M.toggle = function(piece)
  vim.validate("piece", piece, function(value)
    return pieces[value] == true
  end, "one of position, badge, hints, numbers, folds, map")
  options.toggle(config, piece, kept)
  vim.api.nvim__redraw({ valid = false })
end

M.status = function()
  return on and status.text(view.of(vim.api.nvim_get_current_win(), config)) or ""
end

local scope_is_on = function(name)
  return on and config.scope ~= false and config.scope[name] ~= false
end

---@param kind? "all"|"code"|"comments"|"strings"
M.syntax = function(kind)
  if not scope_is_on("syntax") then
    return
  end
  vim.notify("Search scope: " .. scope.syntax(kind))
  vim.api.nvim__redraw({ valid = false })
end

M.here = function()
  if not scope_is_on("here") then
    return
  end
  local cursor = vim.api.nvim_win_get_cursor(0)
  local block = scope.here(vim.api.nvim_get_current_buf(), { row = cursor[1] - 1, col = cursor[2] })
  local where = block and ("lines %d to %d"):format(block[1] + 1, block[3] + 1) or "the whole buffer"
  vim.notify("Search scope: " .. where)
  vim.api.nvim__redraw({ valid = false })
end

M.next = function()
  nav.step(vim.v.count1, config)
end

M.prev = function()
  nav.step(-vim.v.count1, config)
end

M.go = function(n)
  nav.jump(n or 1)
end

M.list = function(opts)
  if config.list ~= false then
    list.open(opts or {})
  end
end

M.quickfix = function(opts)
  if config.list ~= false then
    list.quickfix(opts or {})
  end
end

M.is_enabled = function()
  return on
end

local uninstall = function()
  on = false
  provider.detach()
  vim.on_key(nil, vim.api.nvim_create_namespace("pantry.search.keys"))
  for _, group in ipairs({
    "pantry.search",
    "pantry.search.cache",
    "pantry.search.complete",
    "pantry.search.highlights",
  }) do
    vim.api.nvim_create_augroup(group, {})
  end
  map.hide_all()
  limit.restore()
end

M.disable = function()
  uninstall()
  scope.reset({})
  cache.clear()
  status.publish("")
  vim.api.nvim__redraw({ valid = false })
end

M.setup = function(opts)
  local resolved = options.resolve(opts or {})
  uninstall()
  config, kept, on = resolved, {}, true
  scope.reset({ syntax = scope_is_on("syntax"), here = scope_is_on("here") })
  highlights()
  cache.attach()
  provider.attach(config, refresh_soon)
  follow(config)
  complete.attach(config)
end

return M
