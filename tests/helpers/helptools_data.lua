local t = require("test.testutil")

return function()
  local saved, home

  t.before_each(function()
    saved, home = vim.env.XDG_DATA_HOME, vim.fn.tempname()
    vim.env.XDG_DATA_HOME = home
  end)

  t.after_each(function()
    vim.opt.rtp:remove(vim.fs.joinpath(vim.fn.stdpath("data"), "helptools"))
    vim.env.XDG_DATA_HOME = saved
    vim.fn.delete(home, "rf")
  end)
end
