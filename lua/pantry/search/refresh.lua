local status = require("pantry.search.status")
local strip = require("pantry.search.strip")

local numbers = require("pantry.search.numbers")
local probe = require("pantry.search.probe")
local work_window = require("pantry.work_window")

return function(view_of, scrollbar, number, limit, publish, is_running)
  local draw_scrollbar = function(win, opts)
    local height = vim.api.nvim_win_get_height(win)
    local text_width = vim.api.nvim_win_get_width(win) - vim.fn.getwininfo(win)[1].textoff
    local seen = strip.visible(text_width, height, opts.scrollbar) and view_of(win, opts)
    if not (seen and seen.matches) then
      return scrollbar.hide(win)
    end
    local lines = vim.api.nvim_buf_line_count(vim.api.nvim_win_get_buf(win))
    local top, bottom = vim.fn.line("w0", win) - 1, vim.fn.line("w$", win) - 1
    scrollbar.show(win, strip.cells(lines, top, bottom, seen.matches, seen.matches[seen.place.current], height))
  end

  return function(opts)
    local current = vim.api.nvim_get_current_win()
    local seen = view_of(current, opts)
    limit.raise(seen and seen.matches and not seen.partial and #seen.matches or 0)
    if not is_running() then
      return
    end
    local numbered = {}
    for _, win in ipairs(vim.api.nvim_tabpage_list_wins(0)) do
      if vim.api.nvim_win_is_valid(win) and work_window.is(win) then
        draw_scrollbar(win, opts)
        local shown = opts.numbers ~= false and view_of(win, opts)
        if shown and shown.matches then
          local buf = vim.api.nvim_win_get_buf(win)
          local top, bottom = vim.fn.line("w0", win) - 1, vim.fn.line("w$", win) - 1
          numbered[buf] = number.on_screen(shown, top, bottom, numbered[buf])
        end
      end
    end
    if not (probe.inserting() or probe.typing()) then
      for buf, marks in pairs(numbered) do
        number.show(buf, marks)
      end
      number.keep(numbered)
    end
    publish(status.text(seen))
  end
end
