local cursor = require("pantry.foyer.cursor")

local M = {}

local namespace = vim.api.nvim_create_namespace("pantry.foyer.current")

local GROUP = "PantryFoyerCursorRow"

M.place = function(buf, win, placed)
  vim.api.nvim_buf_clear_namespace(buf, namespace, 0, -1)
  vim.api.nvim_win_set_cursor(win, { placed.line, placed.col })
  local line = placed.line - 1
  local text = vim.api.nvim_buf_get_lines(buf, line, placed.line, false)[1]
  vim.api.nvim_buf_set_extmark(buf, namespace, line, placed.col, { end_col = #text, hl_group = GROUP })
  local used = vim.api.nvim_strwidth(text)
  if placed.to > used then
    vim.api.nvim_buf_set_extmark(buf, namespace, line, 0, {
      virt_text = { { string.rep(" ", placed.to - used), GROUP } },
      virt_text_win_col = used,
    })
  end
end

M.follow = function(buf, state)
  vim.api.nvim_create_autocmd("CursorMoved", {
    buffer = buf,
    callback = function()
      if #state.rows == 0 then
        return
      end
      local lines = vim.tbl_map(function(row)
        return row.line
      end, state.rows)
      local target = cursor.snap(lines, state.rows[state.index].line, vim.api.nvim_win_get_cursor(0)[1])
      state.index = vim.fn.index(lines, target) + 1
      M.place(buf, 0, state.rows[state.index])
    end,
  })
end

return M
