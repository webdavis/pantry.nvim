local keys = require("pantry.keys")
local menu = require("pantry.rsi.menu")

local M = {}

local modes = { insert = "i", cmdline = "c" }
local keymaps = keys.new()
local on = false

M.is_enabled = function()
  return on
end

M.disable = function()
  keymaps.unmap()
  on = false
end

M.setup = function(opts)
  local off = keys.turned_off(opts, "pantry.rsi")
  M.disable()
  for _, key in ipairs(require("pantry.rsi.keys").new()) do
    if not off[vim.keycode(key.lhs)] then
      for mode, short in pairs(modes) do
        local action = key[mode]
        if action then
          keymaps.map(short, key.lhs, function()
            if key.yields_to_menu and menu.is_visible() then
              return key.lhs
            end
            return action(key.lhs)
          end, { expr = true, desc = "rsi: " .. key.desc })
        end
      end
    end
  end
  on = true
end

return M
