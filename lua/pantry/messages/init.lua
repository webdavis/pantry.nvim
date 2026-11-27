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

local enable_ui2 = function()
  if config.ui2 == false then
    return
  end
  local ok, ui2 = pcall(require, "vim._core.ui2")
  if not ok then
    return
  end
  local options = config.ui2 == true and { msg = { target = "msg" } } or config.ui2
  ui2.enable(options)
end

local unmap = function()
  for _, map in ipairs(installed) do
    if vim.fn.maparg(map.lhs, "n", false, true).callback == map.callback then
      vim.keymap.del("n", map.lhs)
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
    table.insert(installed, { lhs = lhs, callback = callback })
  end
end

return M
