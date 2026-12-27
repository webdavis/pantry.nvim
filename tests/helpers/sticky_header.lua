local Helpers = require("tests.helpers")
local n = Helpers.n

local M = {}

-- Waits until a sticky-context header holds `text` and says whether it did.
M.shows = function(text, timeout)
  return n.exec_lua(
    [[
    local text, timeout = ...
    return vim.wait(timeout, function()
      for _, win in ipairs(vim.api.nvim_list_wins()) do
        if vim.w[win].pantry_sticky_context then
          local lines = vim.api.nvim_buf_get_lines(vim.api.nvim_win_get_buf(win), 0, -1, false)
          if table.concat(lines, "\n"):find(text, 1, true) then
            return true
          end
        end
      end
      return false
    end, 10)
  ]],
    text,
    timeout or 1500
  )
end

return M
