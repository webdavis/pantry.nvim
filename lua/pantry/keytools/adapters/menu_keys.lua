local builtin_keys = require("pantry.keytools.builtin_keys")
local index = require("pantry.keytools.adapters.index")
local keymaps = require("pantry.keytools.adapters.keymaps")
local owner = require("pantry.keytools.owner")
local plugins = require("pantry.keytools.adapters.plugins")
local prefix = require("pantry.keytools.adapters.prefix")

local M = {}

local own_keys

M.typed = function(key)
  return vim.fn.keytrans(vim.keycode(key))
end

M.read = function(mode, buffer)
  own_keys = own_keys
    or vim.tbl_map(function(record)
      return vim.tbl_extend("force", record, { keys = vim.tbl_map(M.typed, record.keys) })
    end, builtin_keys.read(index.lines()))
  local records = vim.tbl_filter(function(record)
    return record.desc ~= prefix.desc
  end, owner.named(keymaps.read({ mode }, buffer), plugins.roots()))
  return vim.list_extend(
    records,
    vim.tbl_filter(function(record)
      return record.mode == mode
    end, own_keys)
  )
end

return M
