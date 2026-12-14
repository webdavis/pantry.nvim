local M = {}

local copies, made = {}, {}

local typed_before = function(count, register)
  local named = register and register ~= '"' and '"' .. register or ""
  return named .. ((count or 0) > 0 and count or "")
end

local feed = function(keys, flags)
  vim.api.nvim_feedkeys(vim.keycode(keys), flags, false)
end

M.again = function(keys)
  feed(table.concat(keys), "mi")
end

M.pass = function(keys, count, register)
  feed(typed_before(count, register) .. table.concat(keys), "ni")
end

local copy_of = function(mapping)
  local buffer = mapping.buffer == 1 and vim.api.nvim_get_current_buf() or nil
  local id = table.concat({ mapping.mode, mapping.lhs, buffer or "" }, "\0")
  if not copies[id] then
    made[#made + 1] = { mode = mapping.mode, lhs = ("<Plug>(keytools-%d)"):format(#made + 1), buffer = buffer }
    copies[id] = made[#made]
  end
  local copy = copies[id]
  local opts = {
    expr = mapping.expr == 1,
    noremap = mapping.noremap == 1,
    silent = mapping.silent == 1,
    replace_keycodes = mapping.replace_keycodes == 1 or nil,
    callback = mapping.callback,
  }
  local rhs = mapping.callback and "" or mapping.rhs
  if buffer then
    vim.api.nvim_buf_set_keymap(buffer, copy.mode, copy.lhs, rhs, opts)
  else
    vim.api.nvim_set_keymap(copy.mode, copy.lhs, rhs, opts)
  end
  return copy.lhs
end

M.copy = function(record)
  local mapping = vim.fn.maparg(table.concat(record.keys), record.mode, false, true)
  mapping.mode = record.mode
  return copy_of(mapping)
end

M.run = function(record, count, register, before, after)
  feed(table.concat(after or {}), "mi")
  feed(M.copy(record), "mi")
  feed(typed_before(count, register) .. table.concat(before or {}), "ni")
end

M.disable = function()
  for _, copy in ipairs(made) do
    if not copy.buffer then
      pcall(vim.api.nvim_del_keymap, copy.mode, copy.lhs)
    elseif vim.api.nvim_buf_is_valid(copy.buffer) then
      pcall(vim.api.nvim_buf_del_keymap, copy.buffer, copy.mode, copy.lhs)
    end
  end
  copies, made = {}, {}
end

return M
