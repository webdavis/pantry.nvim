local M = {}

local namespace = vim.api.nvim_create_namespace("pantry.foyer.footer")

M.new = function()
  local footer = {}
  local buf, win, mark, closed_event
  local last

  local forget_window = function()
    if closed_event then
      pcall(vim.api.nvim_del_autocmd, closed_event)
    end
    win, closed_event = nil, nil
  end

  footer.show = function(parent, placed)
    last = { parent = parent, placed = placed }
    if not (buf and vim.api.nvim_buf_is_valid(buf)) then
      buf, mark = vim.api.nvim_create_buf(false, true), nil
      vim.bo[buf].bufhidden = "wipe"
    end
    vim.api.nvim_buf_set_lines(buf, 0, -1, false, { placed.text })
    mark = vim.api.nvim_buf_set_extmark(buf, namespace, 0, 0, {
      id = mark,
      end_col = #placed.text,
      hl_group = "PantryFoyerContext",
    })
    local top = vim.fn.line("w0", parent)
    local config = {
      relative = "win",
      win = parent,
      row = math.max(0, math.min(placed.line - top, vim.api.nvim_win_get_height(parent) - 1)),
      col = placed.col,
      width = placed.width,
      height = 1,
      focusable = false,
      style = "minimal",
      border = "none",
    }
    if win and vim.api.nvim_win_is_valid(win) then
      vim.api.nvim_win_set_config(win, config)
      return
    end
    win = vim.api.nvim_open_win(buf, false, vim.tbl_extend("force", config, { noautocmd = true }))
    vim.wo[win].winhighlight = "NormalFloat:Normal"
    closed_event = vim.api.nvim_create_autocmd("WinClosed", {
      pattern = tostring(win),
      once = true,
      callback = function()
        win, closed_event = nil, nil
        vim.schedule(function()
          if last and vim.api.nvim_win_is_valid(last.parent) then
            footer.show(last.parent, last.placed)
          end
        end)
      end,
    })
  end

  footer.hide = function()
    last = nil
    local open = win
    forget_window()
    if open and vim.api.nvim_win_is_valid(open) then
      vim.api.nvim_win_close(open, true)
    end
  end

  return footer
end

return M
