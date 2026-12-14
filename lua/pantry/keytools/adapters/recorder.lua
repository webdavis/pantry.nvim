local M = {}

local here = debug.getinfo(1, "S").source
local originals, sets = nil, {}
local covered = { [""] = { "n", "x", "s", "o" }, v = { "x", "s" }, ["!"] = { "i", "c" }, l = { "i", "c", "l" } }

local skipped = function(info)
  local file = info.source:gsub("^@", "")
  return info.source == here or info.what == "C" or file == "vim/keymap" or file:match("/vim/keymap%.lua$")
end

local caller = function()
  local level = 2
  local info = debug.getinfo(level, "Sl")
  while info and skipped(info) do
    level = level + 1
    info = debug.getinfo(level, "Sl")
  end
  return info and ("%s:%d"):format(info.source:gsub("^@", ""), info.currentline)
end

local record = function(mode, lhs, buffer)
  local keys, source = vim.fn.keytrans(vim.keycode(lhs)), caller()
  for _, one in ipairs(covered[mode] or { mode }) do
    sets[#sets + 1] = { mode = one, keys = keys, buffer = buffer, source = source }
  end
end

M.start = function(seed)
  sets = vim.list_extend({}, seed)
  originals = { global = vim.api.nvim_set_keymap, buffer = vim.api.nvim_buf_set_keymap }
  vim.api.nvim_set_keymap = function(mode, lhs, rhs, opts)
    record(mode, lhs)
    return originals.global(mode, lhs, rhs, opts)
  end
  vim.api.nvim_buf_set_keymap = function(buffer, mode, lhs, rhs, opts)
    record(mode, lhs, buffer == 0 and vim.api.nvim_get_current_buf() or buffer)
    return originals.buffer(buffer, mode, lhs, rhs, opts)
  end
end

M.stop = function()
  if originals then
    vim.api.nvim_set_keymap = originals.global
    vim.api.nvim_buf_set_keymap = originals.buffer
    originals = nil
  end
end

M.sets = function()
  return sets
end

return M
