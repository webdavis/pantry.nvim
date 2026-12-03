local keys = require("pantry.keys")

local M = {}

local registry = {
  { lhs = "<M-o>", desc = "Show more around the cursor", action = "widen" },
  { lhs = "<M-i>", desc = "Show less around the cursor", action = "narrow" },
}

local keymaps = keys.new()

M.map = function(buf, off)
  for _, key in ipairs(registry) do
    if not off[vim.keycode(key.lhs)] then
      keymaps.map("n", key.lhs, function()
        require("pantry.focus")[key.action]()
      end, { buffer = buf, desc = "focus: " .. key.desc })
    end
  end
end

M.unmap_all = keymaps.unmap

return M
