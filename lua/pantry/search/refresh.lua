local map = require("pantry.search.map")
local status = require("pantry.search.status")
local strip = require("pantry.search.strip")
local view = require("pantry.search.view")
local wrap = require("pantry.search.wrap")

local draw_map = function(win, opts)
  local height = vim.api.nvim_win_get_height(win)
  local text_width = vim.api.nvim_win_get_width(win) - vim.fn.getwininfo(win)[1].textoff
  local seen = strip.visible(text_width, height, opts.map) and view.of(win, opts)
  if not seen then
    return map.hide(win)
  end
  local lines = vim.api.nvim_buf_line_count(vim.api.nvim_win_get_buf(win))
  local top, bottom = vim.fn.line("w0", win) - 1, vim.fn.line("w$", win) - 1
  map.show(win, strip.cells(lines, top, bottom, seen.matches, seen.matches[seen.place.current], height))
end

-- Past its limit Neovim counts again on every jump, so a higher 'maxsearchcount' would only slow those searches down.
local let_neovim_count = function(total)
  if total > vim.o.maxsearchcount and total <= 9999 then
    vim.o.maxsearchcount = total
  end
end

return function(opts)
  local current = vim.api.nvim_get_current_win()
  local seen = view.of(current, opts)
  wrap.follow(current, nil)
  status.publish(status.text(seen))
  let_neovim_count(seen and #seen.matches or 0)
  for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
    if vim.api.nvim_win_is_valid(win) and vim.api.nvim_win_get_config(win).relative == "" then
      draw_map(win, opts)
    end
  end
end
