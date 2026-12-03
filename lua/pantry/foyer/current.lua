local cursor = require("pantry.foyer.cursor")

local M = {}

local namespace = vim.api.nvim_create_namespace("pantry.foyer.current")

M.place = function(buf, win, rows, index)
  vim.api.nvim_buf_clear_namespace(buf, namespace, 0, -1)
  local row = rows[index]
  vim.api.nvim_win_set_cursor(win, { row.line, row.key.from + 1 })
  local line = row.line - 1
  vim.api.nvim_buf_set_extmark(buf, namespace, line, row.interior.from, {
    end_col = row.interior.to,
    hl_group = "PantryFoyerCursorRow",
    priority = 100,
  })
  vim.api.nvim_buf_set_extmark(buf, namespace, line, row.key.from, {
    end_col = row.key.to,
    hl_group = "PantryFoyerKeyCurrent",
    priority = 5000,
  })
  vim.api.nvim_buf_set_extmark(buf, namespace, line, row.bar.from, {
    virt_text = { { "▌", "PantryFoyerCursorBar" } },
    virt_text_pos = "overlay",
    hl_mode = "combine",
  })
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
      M.place(buf, 0, state.rows, state.index)
    end,
  })
end

return M
