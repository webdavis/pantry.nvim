local builtin = require("pantry.yamlect.builtin")
local catalog = require("pantry.yamlect.catalog")
local command = require("pantry.yamlect.command")
local comment = require("pantry.yamlect.comment")
local config = require("pantry.yamlect.config")
local decision = require("pantry.yamlect.decision")
local explanation = require("pantry.yamlect.explanation")
local file = require("pantry.yamlect.file")
local hook = require("pantry.yamlect.hook")
local rules = require("pantry.yamlect.rules")
local session = require("pantry.yamlect.session")
local watch = require("pantry.yamlect.watch")

local M = {}
local active
local detach

M.is_enabled = function()
  return active ~= nil
end

M.disable = function()
  if active then
    detach()
    active, detach = nil, nil
  end
end

M._redetect = function(bufs)
  local current = active
  if current then
    for _, buf in ipairs(bufs) do
      current.redetect(buf)
    end
  end
end

local function buffer_number(buf)
  return (not buf or buf == 0) and vim.api.nvim_get_current_buf() or buf
end

M.explain = function(buf)
  local applied = active and active.get(buffer_number(buf))
  vim.notify(explanation.format(applied), vim.log.levels.INFO)
  return applied and vim.deepcopy(applied)
end

M.set = function(buf, name)
  return assert(active, "yamlect is disabled").set(buffer_number(buf), name)
end

M.reset = function(buf)
  return assert(active, "yamlect is disabled").reset(buffer_number(buf))
end

M.setup = function(opts)
  local configure = config.new({ new_catalog = catalog.new, compile_rules = rules.compile })
  local cfg = configure(opts)
  local decide = decision.new({
    catalog = cfg.catalog,
    read_comment = comment.read,
    match_rules = rules.match,
    detect_builtin = builtin.detect,
  })
  local read_file = file.new({
    fs = vim.fs,
    stat = vim.uv.fs_stat,
    read_lines = vim.api.nvim_buf_get_lines,
    header_line = comment.is_header,
  })
  local sources = { user = cfg.rules }
  M.disable()
  local current = session.new({
    api = vim.api,
    b = vim.b,
    bo = vim.bo,
    is_yaml = hook.is_yaml,
    catalog = cfg.catalog,
    select_type = function(...)
      return vim.ui.select(...)
    end,
    decide = function(path, buf, override)
      return decide(read_file(path, buf), override and { override = override } or sources)
    end,
  })
  local uncommand = command.new(vim.api, {
    explain = { run = M.explain },
    set = {
      run = function(name)
        M.set(nil, name)
      end,
      complete = cfg.catalog.names,
    },
    reset = { run = M.reset },
  })
  local unhook = hook.new(vim.filetype, current.detect)
  local unwatch = watch.new(vim.api, current)
  active = current
  detach = function()
    uncommand()
    unhook()
    unwatch()
    current.disable()
  end
end

return M
