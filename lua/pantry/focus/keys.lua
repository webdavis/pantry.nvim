local M = {}

local registry = {
  { lhs = "<M-o>", desc = "Show more around the cursor", action = "widen" },
  { lhs = "<M-i>", desc = "Show less around the cursor", action = "narrow" },
}

M.new = function(keymaps, actions)
  local mappings = {}

  mappings.map = function(buf, off)
    for _, key in ipairs(registry) do
      if not off[vim.keycode(key.lhs)] then
        keymaps.map("n", key.lhs, function()
          actions[key.action]()
        end, { buffer = buf, desc = "focus: " .. key.desc })
      end
    end
  end

  mappings.unmap_all = keymaps.unmap

  return mappings
end

return M
