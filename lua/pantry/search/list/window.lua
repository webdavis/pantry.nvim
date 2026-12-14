local syntax = require("pantry.search.list.syntax")

local M = {}

local ns = vim.api.nvim_create_namespace("pantry.search.list")

local buffer_of = function(laid)
  local buf = vim.api.nvim_create_buf(false, true)
  vim.bo[buf].bufhidden = "wipe"
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, laid.lines)
  vim.bo[buf].modifiable = false
  syntax.paint(buf, laid)
  for _, mark in ipairs(laid.marks) do
    vim.api.nvim_buf_set_extmark(buf, ns, mark[1], mark[2], { end_col = mark[3], hl_group = mark[4], priority = 200 })
  end
  return buf
end

local show = function(source, place)
  if vim.api.nvim_win_get_buf(source) ~= place.buf then
    vim.api.nvim_win_set_buf(source, place.buf)
  end
  vim.api.nvim_win_set_cursor(source, { place.match.row + 1, place.match.col })
  vim.api.nvim_win_call(source, function()
    vim.cmd("normal! zvzz")
  end)
end

M.open = function(source, laid, title, line)
  local height = math.max(1, math.min(#laid.lines, 10)) + 1
  local buf = buffer_of(laid)
  local origin_buf = vim.api.nvim_win_get_buf(source)
  local origin = vim.api.nvim_win_call(source, vim.fn.winsaveview)
  local win = vim.api.nvim_open_win(buf, true, { split = "below", win = -1, height = height })
  vim.api.nvim_set_hl(ns, "Search", {})
  vim.api.nvim_win_set_hl_ns(win, ns)
  local under_cursor = function()
    return vim.api.nvim_win_is_valid(source) and laid.places[vim.api.nvim_win_get_cursor(win)[1]]
  end
  local leave = function()
    if not vim.api.nvim_win_is_valid(source) then
      return vim.api.nvim_buf_delete(buf, { force = true })
    end
    vim.api.nvim_win_close(win, true)
    vim.api.nvim_set_current_win(source)
    vim.api.nvim_win_set_buf(source, origin_buf)
    vim.fn.winrestview(origin)
  end
  vim.keymap.set("n", "q", leave, { buffer = buf, nowait = true })
  vim.keymap.set("n", "<CR>", function()
    local place = under_cursor()
    if place then
      leave()
      vim.cmd("normal! m'")
      show(source, place)
    end
  end, { buffer = buf, nowait = true })
  vim.api.nvim_create_autocmd("CursorMoved", {
    buffer = buf,
    callback = function()
      local place = under_cursor()
      if place then
        show(source, place)
      end
    end,
  })
  vim.wo[win].winbar = "%#PantrySearchListTitle#" .. title:gsub("%%", "%%%%")
  vim.wo[win].cursorline = true
  vim.wo[win].winfixheight = true
  vim.api.nvim_win_set_cursor(win, { line or 1, 0 })
  vim.bo[buf].filetype = "pantry-search"
  return function()
    if vim.api.nvim_buf_is_valid(buf) then
      leave()
    end
  end
end

return M
