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
})
