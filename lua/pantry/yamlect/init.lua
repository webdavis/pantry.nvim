local builtin = require("pantry.yamlect.builtin")
local catalog = require("pantry.yamlect.catalog")
local comment = require("pantry.yamlect.comment")
local config = require("pantry.yamlect.config")
local decision = require("pantry.yamlect.decision")
local file = require("pantry.yamlect.file")
local hook = require("pantry.yamlect.hook")
local rules = require("pantry.yamlect.rules")
local session = require("pantry.yamlect.session")
local watch = require("pantry.yamlect.watch")

local M = {}
local active
local unhook
local unwatch

M.is_enabled = function()
  return active ~= nil
end

M.disable = function()
  if active then
    unhook()
    unwatch()
    active.disable()
    active, unhook, unwatch = nil, nil, nil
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
  active = session.new({
    api = vim.api,
    b = vim.b,
    bo = vim.bo,
    is_yaml = hook.is_yaml,
    decide = function(path, buf)
      return decide(read_file(path, buf), sources)
    end,
  })
  unhook = hook.new(vim.filetype, active.detect)
  unwatch = watch.new(vim.api, active)
end

return M
