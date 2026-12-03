local M = {}

M.turned_off = function(opts, name)
  vim.validate(name, opts, "table", true)
  local keys = (opts or {}).keys
  vim.validate(name .. ".keys", keys, "table", true)
  local off = {}
  for lhs, on in pairs(keys or {}) do
    vim.validate(name .. ".keys", lhs, "string", false, "key names")
    vim.validate(("%s.keys[%q]"):format(name, lhs), on, "boolean")
    off[vim.keycode(lhs)] = on == false
  end
  return off
end

M.map = function(owned, modes, lhs, rhs, opts)
  vim.keymap.set(modes, lhs, rhs, opts)
  owned[#owned + 1] =
    { modes = type(modes) == "table" and modes or { modes }, lhs = vim.keycode(lhs), rhs = rhs, buffer = opts.buffer }
end

local mapped_lhs = function(key, mode)
  local maps = key.buffer and vim.api.nvim_buf_get_keymap(key.buffer, mode) or vim.api.nvim_get_keymap(mode)
  for _, found in ipairs(maps) do
    if found.callback == key.rhs and vim.keycode(found.lhs) == key.lhs then
      return found.lhs
    end
  end
end

M.unmap = function(owned)
  for _, key in ipairs(owned) do
    if not key.buffer or vim.api.nvim_buf_is_valid(key.buffer) then
      for _, mode in ipairs(key.modes) do
        local lhs = mapped_lhs(key, mode)
        if lhs then
          vim.keymap.del(mode, lhs, { buffer = key.buffer })
        end
      end
    end
  end
end

return M
