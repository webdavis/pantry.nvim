local t = require("test.testutil")

local M = {}

local tracked = setmetatable({}, { __mode = "k" })

M.track = function(instance, name)
  tracked[instance] = name
  return instance
end

local survivors = function()
  if jit then
    jit.flush()
  end
  collectgarbage()
  collectgarbage()
  local names = vim.tbl_values(tracked)
  table.sort(names)
  tracked = setmetatable({}, { __mode = "k" })
  return names
end

M.fail_on_survivors = function()
  t.after_each(function()
    t.eq({}, survivors())
  end)
end

return M
