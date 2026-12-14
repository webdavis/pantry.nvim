local M = {}

local typed_before = function(count, register)
  local named = register and register ~= '"' and '"' .. register or ""
  return named .. ((count or 0) > 0 and count or "")
end

local feed = function(keys, flags)
  vim.api.nvim_feedkeys(vim.keycode(keys), flags, false)
end

M.pass = function(keys, count, register)
  feed(typed_before(count, register) .. table.concat(keys), "ni")
end

M.disable = function() end

return M
