local notices = require("pantry.ansible.present.notices")
local prompt = require("pantry.ansible.results.prompt")
local runner = require("pantry.ansible.run").runner
local float = require("pantry.ansible.results.float").new()
local inventory = require("pantry.ansible.results.inventory").new()

local notify = function(message, level)
  vim.notify(notices.fit(message, vim.v.echospace), level)
end

local hosts = require("pantry.ansible.results.hosts").new({
  float = float,
  ask = prompt.ask,
  notify = notify,
  read = function(root, done)
    inventory.read(runner.tool(root, "ansible-inventory"), root, done)
  end,
})

return require("pantry.ansible.results.part").new({
  runner = runner,
  badges = require("pantry.ansible.results.badges").new({
    marks = require("pantry.ansible.results.marks"),
    path = function(buf)
      return vim.fn.resolve(vim.api.nvim_buf_get_name(buf))
    end,
    resolve = vim.fn.resolve,
    tick = vim.api.nvim_buf_get_changedtick,
    modified = function(buf)
      return vim.bo[buf].modified
    end,
    mtime = function(path)
      local stat = vim.uv.fs_stat(path)
      return stat and stat.mtime.sec or 0
    end,
    buffers = function()
      return vim.tbl_filter(vim.api.nvim_buf_is_loaded, vim.api.nvim_list_bufs())
    end,
  }),
  card = require("pantry.ansible.results.card").new({
    float = float,
    diff = require("pantry.ansible.results.diff"),
    notify = notify,
  }),
  form = require("pantry.ansible.results.form").new({
    float = float,
    pick = hosts.pick,
    ask = prompt.ask,
    secret = prompt.secret,
    notify = notify,
    exists = function(root, file)
      local path = vim.startswith(file, "/") and file or vim.fs.joinpath(root, file)
      return vim.uv.fs_stat(path) ~= nil
    end,
  }),
  inventory = inventory,
  float = float,
  remember = require("pantry.ansible.results.remember").new(
    require("pantry.ansible.run.store").new(vim.fs.joinpath(vim.fn.stdpath("state"), "pantry", "ansible-options.json"))
  ),
  fallback = require("pantry.ansible.results.fallback"),
  quickfix = require("pantry.ansible.results.quickfix"),
  notify = notify,
  cursor_line = function()
    return vim.api.nvim_win_get_cursor(0)[1]
  end,
})
