local M = {}

M.desc = "keytools prefix"

local group, specs, owned = nil, {}, {}

local own = function(buffer)
  owned[buffer] = true
  for _, spec in ipairs(specs) do
    vim.api.nvim_buf_set_keymap(buffer, spec.mode, spec.key, "", {
      nowait = true,
      desc = M.desc,
      callback = spec.callback,
    })
  end
end

M.enable = function(keys, on_prefix)
  specs = vim.tbl_map(function(spec)
    return {
      mode = spec.mode,
      key = spec.key,
      callback = function()
        on_prefix(spec.mode, spec.key)
      end,
    }
  end, keys)
  group = vim.api.nvim_create_augroup("pantry.keytools.prefix", { clear = true })
  vim.api.nvim_create_autocmd("BufEnter", {
    group = group,
    callback = function(event)
      own(event.buf)
    end,
  })
end

M.disable = function()
  if group then
    vim.api.nvim_del_augroup_by_id(group)
  end
  for buffer in pairs(owned) do
    for _, spec in ipairs(vim.api.nvim_buf_is_valid(buffer) and specs or {}) do
      pcall(vim.api.nvim_buf_del_keymap, buffer, spec.mode, spec.key)
    end
  end
  group, specs, owned = nil, {}, {}
end

return M
