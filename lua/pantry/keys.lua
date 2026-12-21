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

local SINGLE_MODES = { v = { "x", "s" }, [""] = { "n", "x", "s", "o" }, ["!"] = { "i", "c" } }

local find = function(buffer, mode, lhs)
  local maps = buffer and vim.api.nvim_buf_get_keymap(buffer, mode) or vim.api.nvim_get_keymap(mode)
  for _, found in ipairs(maps) do
    if vim.keycode(found.lhs) == lhs then
      return found
    end
  end
end

local find_one = function(buffer, mode, lhs, code)
  local found = vim.api.nvim_buf_call(buffer or 0, function()
    return vim.fn.maparg(lhs, mode, false, true)
  end)
  local local_map = found.buffer == 1
  if buffer then
    return local_map and found or nil
  end
  if local_map then
    return find(nil, mode, code)
  end
  return next(found) and found or nil
end

local live = {}

local forget = function(key)
  local others = live[key.id]
  others[key] = nil
  for other in pairs(others) do
    if other.previous and other.previous.callback == key.rhs then
      other.previous = key.previous
    end
  end
  if not next(others) then
    live[key.id] = nil
  end
end

local unmap = function(key)
  forget(key)
  if key.buffer and not vim.api.nvim_buf_is_valid(key.buffer) then
    return
  end
  local found = find(key.buffer, key.mode, key.lhs)
  if found and found.callback == key.rhs then
    vim.keymap.del(key.mode, found.lhs, { buffer = key.buffer })
    if key.previous then
      vim.api.nvim_buf_call(key.buffer or 0, function()
        vim.fn.mapset(key.mode, false, key.previous)
      end)
    end
  end
end

M.new = function()
  local keymaps = {}
  local owned = {}

  keymaps.map = function(modes, lhs, rhs, opts)
    local code = vim.keycode(lhs)
    for _, mode in ipairs(type(modes) == "table" and modes or { modes }) do
      for _, single in ipairs(SINGLE_MODES[mode] or { mode }) do
        local id = ("%s %s %s"):format(opts.buffer or "", single, code)
        local earlier = owned[id]
        local previous = find_one(opts.buffer, single, lhs, code)
        if earlier then
          if previous and previous.callback == earlier.rhs then
            previous = earlier.previous
          end
          forget(earlier)
        end
        local key = { id = id, mode = single, lhs = code, rhs = rhs, buffer = opts.buffer, previous = previous }
        owned[id] = key
        live[id] = live[id] or {}
        live[id][key] = true
      end
    end
    vim.keymap.set(modes, lhs, rhs, opts)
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
