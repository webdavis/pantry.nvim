local notices = require("pantry.ansible.present.notices")

local notify = function(message, level)
  vim.notify(notices.fit(message, vim.v.echospace), level)
end

return require("pantry.ansible.results.part").new({
  runner = require("pantry.ansible.run").runner,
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
    float = require("pantry.ansible.results.float"),
    diff = require("pantry.ansible.results.diff"),
    notify = notify,
  }),
  fallback = require("pantry.ansible.results.fallback"),
  quickfix = require("pantry.ansible.results.quickfix"),
  notify = notify,
  cursor_line = function()
    return vim.api.nvim_win_get_cursor(0)[1]
  end,
})
