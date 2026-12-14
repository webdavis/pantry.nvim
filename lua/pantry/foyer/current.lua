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

M.find = function(rows, target)
  for _, placed in ipairs(rows) do
    if placed.row.target == target then
      return placed
    end
  end
end

M.nearest = function(rows, line)
  local lines = vim.tbl_map(function(placed)
    return placed.line
  end, rows)
  return rows[vim.fn.index(lines, cursor.nearest(lines, line)) + 1]
end

M.follow = function(buf, state)
  vim.api.nvim_create_autocmd("CursorMoved", {
    buffer = buf,
    callback = function()
      local selected = M.find(state.rows, state.target)
      if not selected then
        return
      end
      local lines = vim.tbl_map(function(placed)
        return placed.line
      end, state.rows)
      local line = cursor.snap(lines, selected.line, vim.api.nvim_win_get_cursor(0)[1])
      selected = state.rows[vim.fn.index(lines, line) + 1]
      state.target = selected.row.target
      M.place(buf, 0, selected)
    end,
  })
end

return M
