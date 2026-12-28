local keys = require("pantry.keys")
local Buffer = require("pantry.messages.buffer")
local Recorder = require("pantry.messages.core.recorder")
local validate_ui2 = require("pantry.messages.core.ui2_options")

local M = {}

local defaults = {
  ui2 = true,
  view = "buffer",
  keys = {},
}
local config = defaults
local keymaps = keys.new()
local enabled = false
local ui2_is_ours = false
local history = Recorder.new({
  ui2_messages = function()
    local ok, messages = pcall(require, "vim._core.ui2.messages")
    return ok and messages or nil
  end,
  read_messages = function()
    return vim.api.nvim_exec2("messages", { output = true }).output
  end,
  highlight = function(id)
    return vim.fn.synIDattr(id, "name")
  end,
  now = os.time,
})
local open_history_buffer = Buffer.new({
  date = os.date,
  api = vim.api,
  bo = vim.bo,
  keymap = vim.keymap,
  notify = function(message, level)
    vim.notify(message, level)
  end,
})

local show = function(view)
  if view == "buffer" then
    return open_history_buffer(history.newest_first())
  end
  view(vim.deepcopy(history.newest_first()))
end

M.history = function()
  show(config.view)
end

local actions = {
  history = M.history,
  history_buffer = function()
    show("buffer")
  end,
}

local is_active = function(ui2)
  return ui2.msg ~= nil and (ui2.cfg or {}).enable ~= false
end

local disable_ui2 = function()
  if ui2_is_ours then
    require("vim._core.ui2").enable({ enable = false })
  end
  ui2_is_ours = false
end

local enable_ui2 = function()
  if config.ui2 == false then
    return disable_ui2()
  end
  local ok, ui2 = pcall(require, "vim._core.ui2")
  if not ok then
    return
  end
  local was_active = is_active(ui2)
  local options = config.ui2 == true and { msg = { target = "msg" } } or config.ui2
  ui2.enable(vim.tbl_extend("keep", options, { enable = true }))
  ui2_is_ours = ui2_is_ours or not was_active and is_active(ui2)
end

local validate = function(opts)
  vim.validate("pantry.messages", opts, "table")
  validate_ui2(opts.ui2)
  vim.validate("pantry.messages.view", opts.view, function(view)
    return view == "buffer" or type(view) == "function"
  end, true, '"buffer" or a function')
  vim.validate("pantry.messages.keys", opts.keys, "table", true)
  for lhs, action in pairs(opts.keys or {}) do
    local path = ("pantry.messages.keys[%s]"):format(lhs)
    keys.validate_lhs(path, lhs)
    vim.validate(path, action, function(name)
      return actions[name] ~= nil
    end, '"history" or "history_buffer"')
  end
end

M.setup = function(opts)
  validate(opts or {})
  config = vim.tbl_deep_extend("force", defaults, opts or {})
  enable_ui2()
  history.record()
  keymaps.unmap()
  for lhs, action in pairs(config.keys) do
    keymaps.map("n", lhs, actions[action], { desc = "messages: Show the message history" })
  end
  enabled = true
end

M.disable = function()
  keymaps.unmap()
  history.stop()
  disable_ui2()
  config = defaults
  enabled = false
end

M.is_enabled = function()
  return enabled
end

return M
