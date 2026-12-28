local work_window = require("pantry.work_window")

return function(win, buf)
  return vim.bo[buf].buftype == "" and work_window.is(win)
end
