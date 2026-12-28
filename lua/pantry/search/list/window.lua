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
  local line = math.min(place.match.row + 1, vim.api.nvim_buf_line_count(place.buf))
  vim.api.nvim_win_set_cursor(source, { line, place.match.col })
  vim.api.nvim_win_call(source, function()
    vim.cmd("normal! zvzz")
  end)
end

local window_of = function(buf)
  return vim.iter(vim.api.nvim_tabpage_list_wins(0)):find(function(win)
    return vim.api.nvim_win_get_buf(win) == buf and vim.api.nvim_win_get_config(win).relative == ""
  end)
end

local can_show = function(win, buf)
  return vim.api.nvim_win_is_valid(win) and (vim.api.nvim_win_get_buf(win) == buf or not vim.wo[win].winfixbuf)
end

local view_of = function(win)
  return { win = win, buf = vim.api.nvim_win_get_buf(win), view = vim.api.nvim_win_call(win, vim.fn.winsaveview) }
end

local open_split = function(buf, height)
  local ok, win = pcall(vim.api.nvim_open_win, buf, true, { split = "below", win = -1, height = height })
  if ok then
    return win
  end
  vim.api.nvim_buf_delete(buf, { force = true })
  if not win:find("E36:", 1, true) then
    error(win, 0)
  end
  vim.notify("No room for the list of matches")
end

M.open = function(source, laid, title, line)
  local height = math.max(1, math.min(#laid.lines, 10)) + 1
  local buf = buffer_of(laid)
  local origin = view_of(source)
  local win = open_split(buf, height)
  if not win then
    return nil
  end
  vim.api.nvim_set_hl(ns, "Search", {})
  vim.api.nvim_win_set_hl_ns(win, ns)
  local target_and_place = function()
    local place = laid.places[vim.api.nvim_win_get_cursor(win)[1]]
    if not (place and vim.api.nvim_buf_is_valid(place.buf)) then
      return nil
    end
    if not vim.api.nvim_win_is_valid(origin.win) then
      local other = window_of(place.buf)
      origin = other and view_of(other) or origin
    end
    local target = can_show(origin.win, place.buf) and origin.win or nil
    return target, place
  end
  local leave = function()
    if not vim.api.nvim_win_is_valid(origin.win) then
      return vim.api.nvim_buf_delete(buf, { force = true })
    end
    vim.api.nvim_win_close(win, true)
    vim.api.nvim_set_current_win(origin.win)
    if vim.api.nvim_buf_is_valid(origin.buf) then
      vim.api.nvim_win_set_buf(origin.win, origin.buf)
      vim.fn.winrestview(origin.view)
    end
  end
  vim.keymap.set("n", "q", leave, { buffer = buf, nowait = true })
  vim.keymap.set("n", "<CR>", function()
    local target, place = target_and_place()
    if place then
      target = target or vim.api.nvim_open_win(place.buf, false, { split = "above", win = win })
      leave()
      vim.api.nvim_set_current_win(target)
      vim.cmd("normal! m'")
      show(target, place)
    end
  end, { buffer = buf, nowait = true })
  vim.api.nvim_create_autocmd("CursorMoved", {
    buffer = buf,
    callback = function()
      local target, place = target_and_place()
      if target then
        show(target, place)
      end
    end,
  })
  if vim.api.nvim_win_get_height(win) > 1 then
    vim.wo[win].winbar = "%#PantrySearchListTitle#" .. title:gsub("%%", "%%%%")
  end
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
