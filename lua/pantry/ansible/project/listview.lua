local frame = require("pantry.ansible.frame")
local layout = require("pantry.ansible.core.layout")
local text = require("pantry.ansible.present.text")

local M = {}

local MAX_WIDTH = 100

local editor = function()
  return { columns = vim.o.columns, lines = vim.o.lines }
end

local plain = function(row)
  return type(row) == "string" and row or text.plain(row)
end

local fitted = function(view)
  local width = math.max(text.width(view.title), text.width(plain(view.legend))) + 2
  for _, line in ipairs(view.body) do
    width = math.max(width, text.width(plain(line)) + 1)
  end
  return layout.card(editor(), width, #view.body)
end

M.new = function()
  local list = {}
  local shown

  list.close = function()
    if not shown then
      return
    end
    local closing = shown
    shown = nil
    local inside = vim.api.nvim_get_current_win() == closing.win
    pcall(vim.api.nvim_del_augroup_by_id, closing.group)
    pcall(vim.api.nvim_win_close, closing.win, true)
    if inside and vim.api.nvim_win_is_valid(closing.back) then
      vim.api.nvim_set_current_win(closing.back)
    end
  end

  list.showing = function(token)
    return shown ~= nil and shown.token == token
  end

  list.open = function(spec)
    list.close()
    local view = spec.view(layout.card(editor(), MAX_WIDTH, 1).width)
    local back = vim.api.nvim_get_current_win()
    local body = frame.buffer("ansible://" .. spec.kind, "pantry-ansible-" .. spec.kind)
    frame.paint(body, view.body)
    local win = vim.api.nvim_open_win(body, true, frame.config(fitted(view), view.title, view.legend))
    frame.opaque(win)
    vim.wo[win].cursorline = true
    vim.wo[win].wrap = false
    shown = { win = win, back = back, token = spec.token }
    shown.group = vim.api.nvim_create_augroup("pantry.ansible.list", {})
    vim.api.nvim_create_autocmd({ "WinLeave", "VimResized" }, {
      group = shown.group,
      callback = function()
        vim.schedule(list.close)
      end,
    })
    local row_here = function()
      return view.rows[vim.api.nvim_win_get_cursor(win)[1]]
    end
    for _, lhs in ipairs({ "q", "<Esc>" }) do
      vim.keymap.set("n", lhs, list.close, { buffer = body, nowait = true })
    end
    for lhs, run in pairs(spec.keys) do
      vim.keymap.set("n", lhs, function()
        run(row_here())
      end, { buffer = body, nowait = true })
    end
    if spec.cursor and spec.cursor <= #view.body then
      vim.api.nvim_win_set_cursor(win, { spec.cursor, 0 })
    end
  end

  return list
end

return M
