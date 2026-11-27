local keys = require("pantry.keys")

local M = {}

local registry = {
  { lhs = "<M-o>", desc = "Show more around the cursor", action = "widen" },
  { lhs = "<M-i>", desc = "Show less around the cursor", action = "narrow" },
}

local mapped = {}

M.map = function(buf, opts)
  local off = keys.turned_off(opts)
  local owned = {}
  for _, key in ipairs(registry) do
    if not off[vim.keycode(key.lhs)] then
      keys.map(owned, "n", key.lhs, function()
        require("pantry.focus")[key.action]()
      end, { buffer = buf, desc = "focus: " .. key.desc })
    end
  end
  mapped[buf] = owned
end

M.unmap_all = function()
  for _, owned in pairs(mapped) do
    keys.unmap(owned)
  end
  mapped = {}
end

return M
