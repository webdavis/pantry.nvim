local style = require("pantry.ansible.present.style")
local text = require("pantry.ansible.present.text")

local M = {}

local namespace = vim.api.nvim_create_namespace("pantry.ansible.frame")

M.namespace = namespace

-- The user's 'winborder', or rounded without one, since the title and the keys sit in the border.
M.border = function()
  local border = vim.o.winborder
  if border == "" or border == "none" then
    return "rounded"
  end
end

M.name = function(buf, name)
  if not pcall(vim.api.nvim_buf_set_name, buf, name) then
    vim.api.nvim_buf_set_name(buf, ("%s/%d"):format(name, buf))
  end
end

M.buffer = function(name, filetype, bufhidden)
  local buf = vim.api.nvim_create_buf(false, true)
  vim.bo[buf].bufhidden = bufhidden or "wipe"
  vim.bo[buf].modifiable = false
  M.name(buf, name)
  vim.bo[buf].filetype = filetype
  return buf
end

-- A float of the given size and place, bordered, with a title and the keys in the border.
M.config = function(rect, title, footer)
  return {
    relative = "editor",
    row = rect.row,
    col = rect.col,
    width = rect.width,
    height = rect.height,
    style = "minimal",
    border = M.border(),
    title = title and { { text.clip(title, rect.width), style.HEADING } } or nil,
    title_pos = title and "left" or nil,
    footer = footer,
    footer_pos = footer and "left" or nil,
    zindex = 60,
  }
end

-- Nothing under a float of the jar shows through it.
M.opaque = function(win)
  vim.wo[win].winblend = 0
end

M.inset = function(win)
  vim.wo[win].foldcolumn = "1"
  vim.wo[win].winhighlight = "FoldColumn:NormalFloat"
end

-- Writes rows into a buffer. A row is a string, or a list of chunks { text, highlight group or nil }.
M.paint = function(buf, rows)
  local lines, marks = {}, {}
  for index, row in ipairs(rows) do
    if type(row) == "string" then
      lines[index] = row
    else
      local parts, col = {}, 0
      for _, chunk in ipairs(row) do
        parts[#parts + 1] = chunk[1]
        if chunk[2] and chunk[1] ~= "" then
          marks[#marks + 1] = { index - 1, col, col + #chunk[1], chunk[2] }
        end
        col = col + #chunk[1]
      end
      lines[index] = table.concat(parts)
    end
  end
  vim.bo[buf].modifiable = true
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  vim.bo[buf].modifiable = false
  vim.api.nvim_buf_clear_namespace(buf, namespace, 0, -1)
  for _, mark in ipairs(marks) do
    vim.api.nvim_buf_set_extmark(buf, namespace, mark[1], mark[2], { end_col = mark[3], hl_group = mark[4] })
  end
end

M.confirm = function(question, title, effect)
  local keys = style.legend({ { "y", "yes" }, { "Enter", "default: no" } })
  local width = math.min(vim.o.columns - 2, math.max(text.width(effect), text.width(text.plain(keys))) + 2)
  local config = M.config({
    row = math.max(0, vim.o.lines - 9),
    col = math.floor((vim.o.columns - width - 2) / 2),
    width = width,
    height = 1,
  }, " " .. title .. " ", keys)
  config.focusable, config.zindex, config.noautocmd = false, 80, true
  local buf = M.buffer("ansible://question", "pantry-ansible-question")
  M.paint(buf, { { { " " .. effect, style.CHANGED } } })
  local win = vim.api.nvim_open_win(buf, false, config)
  M.opaque(win)
  vim.cmd.echohl("Question")
  local asked, answer = pcall(vim.fn.input, { prompt = question .. " [y/N] ", cancelreturn = "" })
  vim.cmd.echohl("None")
  if vim.api.nvim_win_is_valid(win) then
    vim.api.nvim_win_close(win, true)
  end
  return asked and answer:lower():match("^y") ~= nil
end

return M
