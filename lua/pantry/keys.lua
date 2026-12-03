local M = {}

local MAX_KEY_LENGTH = 50

M.validate_lhs = function(path, lhs)
  vim.validate(path, lhs, function(key)
    return type(key) == "string" and key ~= "" and #vim.keycode(key) <= MAX_KEY_LENGTH
  end, ("a key encoded as 1 to %d bytes"):format(MAX_KEY_LENGTH))
end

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

local unmap_mode = function(key, mode)
  local maps = key.buffer and vim.api.nvim_buf_get_keymap(key.buffer, mode) or vim.api.nvim_get_keymap(mode)
  for _, found in ipairs(maps) do
    if found.callback == key.rhs and vim.keycode(found.lhs) == key.lhs then
      local modes = #found.mode > 1 and vim.split(found.mode, "") or vim.trim(found.mode)
      vim.keymap.del(modes, found.lhs, { buffer = key.buffer })
    end
  end
end

local unmap = function(key)
  if key.buffer and not vim.api.nvim_buf_is_valid(key.buffer) then
    return
  end
  for _, mode in ipairs(key.modes) do
    unmap_mode(key, mode)
  end
end

M.new = function()
  local keymaps = {}
  local owned = {}

  keymaps.map = function(modes, lhs, rhs, opts)
    vim.keymap.set(modes, lhs, rhs, opts)
    modes = type(modes) == "table" and modes or { modes }
    local key = { modes = modes, lhs = vim.keycode(lhs), rhs = rhs, buffer = opts.buffer }
    owned[("%s %s %s"):format(key.buffer or "", table.concat(modes), key.lhs)] = key
  end

  keymaps.unmap = function()
    for _, key in pairs(owned) do
      unmap(key)
    end
    owned = {}
  end

  return keymaps
end

return M
