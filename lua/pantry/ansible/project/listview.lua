local placement = require("pantry.ansible.project.core.placement")

local M = {}

local scratch = function(lines)
  local buf = vim.api.nvim_create_buf(false, true)
  vim.bo[buf].bufhidden = "wipe"
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  vim.bo[buf].modifiable = false
  return buf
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
    for _, win in ipairs({ closing.win, closing.legend }) do
      pcall(vim.api.nvim_win_close, win, true)
    end
    if inside and vim.api.nvim_win_is_valid(closing.back) then
      vim.api.nvim_set_current_win(closing.back)
    end
  end

  list.showing = function(token)
    return shown ~= nil and shown.token == token
  end

  list.open = function(spec)
    list.close()
    local probe = placement.place(vim.o.columns, vim.o.lines, 0)
    local view = spec.view(probe.width)
    local place = placement.place(vim.o.columns, vim.o.lines, #view.body)
    local back = vim.api.nvim_get_current_win()
    local body = scratch(view.body)
    local win = vim.api.nvim_open_win(body, true, {
      relative = "editor",
      row = place.row,
      col = place.col,
      width = place.width,
      height = place.height - 1,
      style = "minimal",
      border = "none",
      zindex = 50,
    })
    vim.wo[win].winbar = view.title:gsub("%%", "%%%%")
    vim.wo[win].cursorline = true
    vim.wo[win].wrap = false
    local legend = vim.api.nvim_open_win(scratch({ view.legend }), false, {
      relative = "editor",
      row = place.row + place.height - 1,
      col = place.col,
      width = place.width,
      height = 1,
      style = "minimal",
      border = "none",
      zindex = 50,
      focusable = false,
    })
    vim.wo[legend].winhighlight = "Normal:Comment"
    shown = { win = win, legend = legend, back = back, token = spec.token }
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
