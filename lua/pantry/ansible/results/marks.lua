local fit = require("pantry.ansible.results.core.room")

local M = {}

local namespace = vim.api.nvim_create_namespace("pantry.ansible.results")

-- The cells that the text of other plugins takes: at the end of the line, against the window's edge, and at columns of
-- the window.
local neighbours = function(buf, row)
  local after, edge, columns = 0, 0, {}
  local marks = vim.api.nvim_buf_get_extmarks(buf, -1, { row, 0 }, { row, -1 }, { details = true, type = "virt_text" })
  for _, mark in ipairs(marks) do
    local details, width = mark[4], 0
    for _, chunk in ipairs(details.virt_text or {}) do
      width = width + vim.api.nvim_strwidth(chunk[1])
    end
    if details.virt_text_win_col then
      columns[#columns + 1] = { first = details.virt_text_win_col, stop = details.virt_text_win_col + width }
    elseif details.virt_text_pos == "eol" or details.virt_text_pos == "eol_right_align" then
      after = after + width + 1
    elseif details.virt_text_pos == "right_align" then
      edge = edge + width + 1
    end
  end
  return after, edge, columns
end

-- The cells for the badge, and the cells to leave free between it and the window's edge.
local room = function(win, buf, row)
  local after, right, columns = neighbours(buf, row)
  local info = vim.fn.getwininfo(win)[1]
  local width = info.width - info.textoff
  local used = vim.fn.virtcol({ row + 1, "$" }, false, win) - 1
  local free = fit(width, math.max(used - info.leftcol, 0), vim.wo[win].wrap) - after
  local start = width - free
  for _, column in ipairs(columns) do
    if column.stop > start then
      right = math.max(right, width - column.first + 1)
    end
  end
  return free - right, right
end

M.start = function(lookup)
  vim.api.nvim_set_decoration_provider(namespace, {
    on_win = function(_, _, buf)
      return lookup.has(buf)
    end,
    on_line = function(_, win, buf, row)
      local space, right
      local badge, failed = lookup.badge(buf, row + 1, function()
        space, right = room(win, buf, row)
        return space
      end)
      if badge then
        local chunks = { { badge, failed and "DiagnosticError" or "Comment" } }
        if right > 0 then
          table.insert(chunks, 1, { (" "):rep(space - vim.api.nvim_strwidth(badge)) })
        end
        vim.api.nvim_buf_set_extmark(buf, namespace, row, 0, {
          virt_text = chunks,
          virt_text_pos = right > 0 and "eol" or "eol_right_align",
          -- Neovim draws the text of a higher priority after the others, so theirs keeps its place.
          priority = 10000,
          hl_mode = "combine",
          ephemeral = true,
        })
      end
    end,
  })
end

M.stop = function()
  vim.api.nvim_set_decoration_provider(namespace, {})
end

M.redraw = function()
  vim.api.nvim__redraw({ valid = false, flush = true })
end

return M
