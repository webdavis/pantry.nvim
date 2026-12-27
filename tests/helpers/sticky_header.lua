local Helpers = require("tests.helpers")
local n = Helpers.n

local M = {}

M.SOURCE = {
  "local M = {}",
  "",
  "M.run = function(items)",
  "  for _, item in ipairs(items) do",
  "    if item.ready then",
  "      item:go()",
  "      item:rest()",
  "      item:stop()",
  "      item:log()",
  "      item:close()",
  "    end",
  "  end",
  "end",
  "",
  "return M",
}

M.open_source = function()
  n.api.nvim_buf_set_lines(0, 0, -1, false, M.SOURCE)
  n.api.nvim_set_option_value("filetype", "lua", { buf = 0 })
  n.api.nvim_set_option_value("number", true, { win = 0 })
  n.api.nvim_set_option_value("scrolloff", 0, { win = 0 })
end

M.scroll_to = function(top_line, cursor_line)
  n.fn.winrestview({ topline = top_line, lnum = cursor_line })
  n.exec_lua([[vim.api.nvim_exec_autocmds("WinScrolled", {})]])
end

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
