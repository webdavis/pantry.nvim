local M = {}

local here = debug.getinfo(1, "S").source
local originals, sets = nil, {}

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

local record = function(mode, lhs)
  sets[#sets + 1] = { mode = mode, keys = vim.fn.keytrans(vim.keycode(lhs)), source = caller() }
end

M.start = function(seed)
  sets = vim.list_extend({}, seed)
  originals = { global = vim.api.nvim_set_keymap }
  vim.api.nvim_set_keymap = function(mode, lhs, rhs, opts)
    record(mode, lhs)
    return originals.global(mode, lhs, rhs, opts)
  end
end

M.stop = function()
  if originals then
    vim.api.nvim_set_keymap = originals.global
    originals = nil
  end
end

M.sets = function()
  return sets
end

return M
