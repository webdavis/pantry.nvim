local row_of = require("pantry.search.order").row

local M = {}

M.marks = function(view, top, bottom)
  local marks = {}
  local index = vim.list.bisect(view.matches, { row = top }, { key = row_of })
  while view.matches[index] and view.matches[index].row <= bottom do
    local match = view.matches[index]
    table.insert(marks, { row = match.row, col = match.end_col, text = ("‹%d›"):format(index) })
    index = index + 1
  end
  return marks
end

local ns = vim.api.nvim_create_namespace("pantry.search.numbers")

local clear = function(entry)
  if vim.api.nvim_buf_is_valid(entry.buf) then
    vim.api.nvim_buf_clear_namespace(entry.buf, ns, 0, -1)
  end
end

local key_of = function(marks)
  local keys = {}
  for at, mark in pairs(marks) do
    table.insert(keys, at .. ":" .. mark.text)
  end
  table.sort(keys)
  return table.concat(keys, " ")
end

-- Neovim draws no inline text from a decoration provider, so the numbers are real marks kept in step with the view.
M.new = function(buffer_cache)
  local drawn = buffer_cache(clear)
  local number = {}

  number.show = function(buf, marks)
    local key = key_of(marks)
    if drawn[buf] and drawn[buf].key == key then
      return
    end
    vim.api.nvim_buf_clear_namespace(buf, ns, 0, -1)
    for _, mark in pairs(marks) do
      vim.api.nvim_buf_set_extmark(buf, ns, mark.row, mark.col, {
        virt_text = { { mark.text, "PantrySearchNumber" } },
        virt_text_pos = "inline",
      })
    end
    drawn[buf] = { buf = buf, key = key }
  end

  number.keep = function(bufs)
    for buf, entry in pairs(drawn) do
      if not bufs[buf] then
        drawn[buf] = nil
        clear(entry)
      end
    end
  end

  number.on_screen = function(view, top, bottom, into)
    into = into or {}
    for _, mark in ipairs(M.marks(view, top, bottom)) do
      into[mark.row .. ":" .. mark.col] = mark
    end
    return into
  end

  return number
end

return M
