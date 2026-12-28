local M = {}

local registry = {
  { lhs = "<M-o>", desc = "Show more around the cursor", action = "widen" },
  { lhs = "<M-i>", desc = "Show less around the cursor", action = "narrow" },
}

M.new = function(keymaps, actions)
  local mappings = {}

  mappings.map = function(buf, off)
    if vim.bo[buf].buftype ~= "" then
      return
    end
    local occupied = {}
    for _, mapping in ipairs(vim.api.nvim_buf_get_keymap(buf, "n")) do
      occupied[vim.keycode(mapping.lhs)] = true
    end
    for _, key in ipairs(registry) do
      local lhs = vim.keycode(key.lhs)
      if not off[lhs] and not occupied[lhs] then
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
