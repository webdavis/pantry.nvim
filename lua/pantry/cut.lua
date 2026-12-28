local M = {}

local cells = vim.api.nvim_strwidth

-- The start of `text` that fits in `room` cells. An accent stored as a character of its own stays with its letter.
M.start = function(text, room)
  local kept = math.min(vim.fn.strchars(text, true), room)
  while cells(text) > room do
    text = vim.fn.strcharpart(text, 0, kept, true)
    kept = kept - 1
  end
  return text
end

M.right = function(text, room)
  if cells(text) <= room then
    return text
  elseif room < 1 then
    return ""
  end
  return M.start(text, room - 1) .. "…"
end

M.left = function(text, room)
  if cells(text) <= room then
    return text
  elseif room < 1 then
    return ""
  end
  local kept = text
  while cells(kept) > room - 1 do
    kept = vim.fn.strcharpart(kept, 1)
  end
  return "…" .. kept
end

M.middle = function(text, room)
  local count = vim.fn.strchars(text)
  local shown, kept = text, count
  while cells(shown) > room and kept > 0 do
    kept = kept - 1
    local head = math.ceil(kept / 2)
    shown = vim.fn.strcharpart(text, 0, head) .. "…" .. vim.fn.strcharpart(text, count - kept + head)
  end
  return shown
end

return M
