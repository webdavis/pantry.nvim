local history = require("pantry.messages.history")

local M = {}

local defaults = {
  ui2 = true,
  view = "buffer",
  keys = {},
}
local MAX_KEY_LENGTH = 50
local config = defaults
local installed = {}
local enabled = false
local ui2_is_ours = false

local show = function(view)
  if view == "buffer" then
    return require("pantry.messages.buffer")(history.newest_first())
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

local unmap = function()
  for _, found in ipairs(vim.api.nvim_get_keymap("n")) do
    for _, map in ipairs(installed) do
      if found.callback == map.callback and vim.keycode(found.lhs) == map.lhs then
        vim.keymap.del("n", found.lhs)
      end
    end
  end
  installed = {}
end

local mappable = function(lhs)
  return type(lhs) == "string" and lhs ~= "" and #vim.keycode(lhs) <= MAX_KEY_LENGTH
end

local validate = function(opts)
  vim.validate("pantry.messages", opts, "table")
  vim.validate("pantry.messages.ui2", opts.ui2, { "boolean", "table" }, true)
  vim.validate("pantry.messages.view", opts.view, function(view)
    return view == "buffer" or type(view) == "function"
  end, true, '"buffer" or a function')
  vim.validate("pantry.messages.keys", opts.keys, "table", true)
  for lhs, action in pairs(opts.keys or {}) do
    vim.validate(("pantry.messages.keys[%s]"):format(lhs), lhs, mappable, false, "a key of 1 to 50 characters")
    vim.validate(("pantry.messages.keys[%s]"):format(lhs), action, function(name)
      return actions[name] ~= nil
    end, '"history" or "history_buffer"')
  end
end

M.setup = function(opts)
  validate(opts or {})
  config = vim.tbl_deep_extend("force", defaults, opts or {})
  enable_ui2()
  history.record()
  unmap()
  for lhs, action in pairs(config.keys) do
    local callback = actions[action]
    vim.keymap.set("n", lhs, callback, { desc = "messages: Show the message history" })
    table.insert(installed, { lhs = vim.keycode(lhs), callback = callback })
  end
  enabled = true
end

M.disable = function()
  unmap()
  history.stop()
  disable_ui2()
  config = defaults
  enabled = false
end

M.is_enabled = function()
  return enabled
end

return M
