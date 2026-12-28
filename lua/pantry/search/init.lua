local budget = require("pantry.search.budget")
local cache = require("pantry.search.cache")
local complete = require("pantry.search.complete")
local cursor_of = require("pantry.search.cursor")
local follow = require("pantry.search.follow")
local highlights = require("pantry.search.highlights")
local limit = require("pantry.search.limit")
local list = require("pantry.search.list")
local scrollbar = require("pantry.search.scrollbar")
local matches = require("pantry.search.matches")
local native_count = require("pantry.search.native_count")
local nav = require("pantry.search.nav")
local numbers = require("pantry.search.numbers")
local options = require("pantry.search.options")
local probe = require("pantry.search.probe")
local provider = require("pantry.search.provider")
local refresh = require("pantry.search.refresh")
local redraw = require("pantry.search.redraw")
local scope = require("pantry.search.scope")
local status = require("pantry.search.status")
local view = require("pantry.search.view")
local wrap = require("pantry.search.wrap")

local M = {}

local publish = status.new(function()
  vim.api.nvim_exec_autocmds("User", { pattern = "PantrySearch", modeline = false })
end)

-- Neovim lets no window or text change while it computes a completion. The redraw that ends it updates again.
local unless_locked = function(update, config)
  local ok, problem = pcall(update, config)
  if not ok and not problem:find("E565:", 1, true) then
    error(problem, 0)
  end
end

local new_session = function()
  local registry = cache.new()
  local start = budget.new(vim.uv.hrtime, 20)
  local scoped = scope.new(registry.buf(), registry.buf(), start)
  local dialect = probe.dialect()
  local prepare, invalidate_native = matches.new(registry.buf(), probe, scoped.apply, dialect.options, start)
  local view_of = view.new(prepare, scoped.label)
  local wrapping = wrap.new()
  local check = redraw.new(registry.win(), vim.api.nvim__redraw)
  local following = follow.new(view_of, check, wrapping, invalidate_native, dialect)
  local number = numbers.new(registry.buf)
  local attach_provider = provider.new(view_of, registry.win(), registry.win(), registry.win(), registry.win(), number)
  local completion = complete.new()
  local search_limit = limit.new(vim.o)
  local native = native_count.new(vim.o)
  local instance =
    { view_of = view_of, scope = scoped, nav = nav.new(prepare, wrapping, scoped), list = list.new(prepare) }
  local running, queued = false, false
  local update = refresh(view_of, scrollbar.new(registry.win), number, search_limit, publish, function()
    return running
  end)

  local refresh_soon = function()
    if queued then
      return
    end
    queued = true
    vim.schedule(function()
      queued = false
      if running then
        unless_locked(update, instance.config)
      end
    end)
  end

  instance.show_count = function(config)
    native.hide(config.position ~= false and not config.native_count)
  end

  instance.attach = function(config)
    instance.config, running = config, true
    instance.show_count(config)
    highlights.attach()
    registry.attach()
    attach_provider(config, refresh_soon)
    following.attach(config)
    completion.attach(config)
  end

  instance.detach = function()
    running = false
    instance.list.close()
    provider.detach()
    following.detach()
    registry.detach()
    completion.detach()
    highlights.detach()
    wrapping.clear()
    scoped.clear()
    registry.clear()
    search_limit.restore()
    native.hide(false)
  end

  return instance
end

local config, kept, on = {}, {}, false
local session = new_session()

local pieces = { position = true, badge = true, hints = true, numbers = true, folds = true, scrollbar = true }

---@param piece "position"|"badge"|"hints"|"numbers"|"folds"|"scrollbar"
M.toggle = function(piece)
  vim.validate("piece", piece, function(value)
    return pieces[value] == true
  end, "one of position, badge, hints, numbers, folds, scrollbar")
  options.toggle(config, piece, kept)
  session.show_count(config)
  vim.api.nvim__redraw({ valid = false })
end

M.status = function()
  return on and status.text(session.view_of(vim.api.nvim_get_current_win(), config)) or ""
end

local scope_is_on = function(name)
  return on and config.scope ~= false and config.scope[name] ~= false
end

---@param kind? "all"|"code"|"comments"|"strings"
M.syntax = function(kind)
  if not scope_is_on("syntax") then
    return
  end
  vim.notify("Search scope: " .. session.scope.syntax(kind))
  vim.api.nvim__redraw({ valid = false })
end

M.here = function()
  if not scope_is_on("here") then
    return
  end
  local block = session.scope.here(vim.api.nvim_get_current_buf(), cursor_of(0))
  local where = block and ("lines %d to %d"):format(block[1] + 1, block[3] + 1) or "the whole buffer"
  vim.notify("Search scope: " .. where)
  vim.api.nvim__redraw({ valid = false })
end

M.next = function()
  session.nav.step(vim.v.count1, config)
end

M.prev = function()
  session.nav.step(-vim.v.count1, config)
end

M.go = function(n)
  session.nav.jump(n or 1)
end

M.list = function(opts)
  if config.list ~= false then
    session.list.open(opts or {})
  end
end

M.quickfix = function(opts)
  if config.list ~= false then
    session.list.quickfix(opts or {})
  end
end

M.is_enabled = function()
  return on
end

M.disable = function()
  on = false
  session.detach()
  session = new_session()
  publish("")
  vim.api.nvim__redraw({ valid = false })
end

M.setup = function(opts)
  local resolved = options.resolve(opts == nil and {} or opts)
  on = false
  session.detach()
  config, kept, on = resolved, {}, true
  session = new_session()
  session.attach(config)
end

return M
