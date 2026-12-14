local entries = require("pantry.keytools.core.menu.entries")

local M = {}

local untypable = { ["<Plug>"] = true, ["<SNR>"] = true }

-- Neovim's key index writes groups such as g{char} and z{char} as taking a character.
local takes_any_character = function(entry)
  local record = entry.mapping
  return record ~= nil
    and entries.neovims_own(record)
    and record.arg ~= nil
    and record.arg ~= "motion"
    and record.arg ~= "char"
end

M.of = function(key_table, mode, exclude)
  local found = {}
  for _, entry in ipairs(key_table.follow(mode, {})) do
    if
      entry.longer
      and not takes_any_character(entry)
      and not untypable[entry.key]
      and not vim.list_contains(exclude, entry.key)
    then
      found[#found + 1] = entry.key
    end
  end
  return found
end

return M
