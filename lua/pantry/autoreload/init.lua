local buffers = require("pantry.autoreload.buffers")
local defer = require("pantry.defer")(vim.defer_fn)
local disk = require("pantry.disk")
local feedback = require("pantry.autoreload.feedback")
local highlight = require("pantry.autoreload.highlight")
local native = require("pantry.autoreload.native")
local report = require("pantry.autoreload.report")
local watcher = require("pantry.autoreload.watcher")

local M = {}

local following
local highlights
local notices

M.disable = function()
  if not following then
    return
  end
  following.close()
  following = nil
  buffers.detach()
  report.detach()
  highlights.clear()
  highlights = nil
  if notices then
    notices.stop()
    highlight.undefine()
    notices = nil
  end
end

M.is_enabled = function()
  return following ~= nil
end

local check_known = function(path, values, known)
  for key in pairs(values) do
    vim.validate(path .. "." .. tostring(key), key, function(name)
      return known[name] == true
    end, false, "a known option")
  end
end

local validate = function(opts)
  check_known("pantry.autoreload", opts, { enabled = true, highlight = true, notify = true })
  vim.validate("pantry.autoreload.highlight", opts.highlight, function(value)
    return value == false or type(value) == "table"
  end, true, "false or a table")
  if type(opts.highlight) == "table" then
    check_known("pantry.autoreload.highlight", opts.highlight, { timeout = true })
    vim.validate("pantry.autoreload.highlight.timeout", opts.highlight.timeout, function(timeout)
      return type(timeout) == "number" and timeout >= 0 and timeout % 1 == 0
    end, true, "a whole number of milliseconds")
  end
  vim.validate("pantry.autoreload.notify", opts.notify, "boolean", true)
end

M.setup = function(opts)
  vim.validate("pantry.autoreload", opts, "table", true)
  opts = opts or {}
  validate(opts)
  M.disable()
  following = watcher.new(disk, {
    new_watcher = vim.uv.new_fs_event,
    schedule = vim.schedule,
    native = native.watches,
    autoread = native.autoread,
    path = buffers.file_path,
    loaded = vim.api.nvim_buf_is_loaded,
    modified = function(buf)
      return vim.bo[buf].modified
    end,
    edit = function(buf)
      vim.api.nvim_buf_call(buf, vim.cmd.edit)
    end,
    checktime = vim.cmd.checktime,
  })
  buffers.attach(following)
  highlights = highlight.new(vim.hl.range)
  notices = feedback.new(opts, {
    highlight = highlights.show,
    notify = function(message)
      vim.notify(message)
    end,
    name = function(buf)
      return vim.fs.basename(vim.api.nvim_buf_get_name(buf))
    end,
    width = function()
      return vim.v.echospace
    end,
    defer = defer,
  })
  if notices then
    highlight.define()
    report.attach(notices.reload)
  end
end

return M
