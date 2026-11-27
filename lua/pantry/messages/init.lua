local history = require("pantry.messages.history")

local M = {}

local defaults = {
  ui2 = true,
  view = "auto",
  keys = {},
}
local config = defaults
local installed = {}

local views = {
  buffer = function()
    return require("pantry.messages.buffer")
  end,
  snacks = function()
    return require("pantry.messages.snacks")
  end,
  auto = function()
    local has_snacks = pcall(require, "snacks")
    return require("pantry.messages." .. (has_snacks and "snacks" or "buffer"))
  end,
}

local show = function(view)
  views[view]()(history.newest_first())
end

local actions = {
  history = function()
    show(config.view)
  end,
  history_buffer = function()
    show("buffer")
  end,
  history_snacks = function()
    show("snacks")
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

M.setup = function(opts)
  config = vim.tbl_deep_extend("force", defaults, opts or {})
  enable_ui2()
  history.record()
  unmap()
  for lhs, action in pairs(config.keys) do
    local unknown = "pantry.messages: %s maps to unknown action %q, expected history, history_buffer or history_snacks"
    local callback = actions[action] or error(unknown:format(lhs, action))
    vim.keymap.set("n", lhs, callback, { desc = "messages: Show the message history" })
    table.insert(installed, { lhs = lhs, callback = callback })
  end
end

return M
