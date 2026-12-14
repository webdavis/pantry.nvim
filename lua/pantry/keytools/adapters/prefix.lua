local M = {}

M.desc = "keytools prefix"

local group, specs, owned = nil, {}, {}

local starts = function(mapping, raw)
  return vim.startswith(mapping.lhsraw, raw) or vim.startswith(mapping.lhsrawalt or "", raw)
end

local first_for = function(mappings, raw)
  for _, mapping in ipairs(mappings) do
    if starts(mapping, raw) then
      return mapping
    end
  end
end

local exact = function(mapping, raw)
  return mapping ~= nil and (mapping.lhsraw == raw or mapping.lhsrawalt == raw)
end

local mine = function(mapping, raw)
  return exact(mapping, raw) and mapping.desc == M.desc
end

local someone_elses = function(mappings, raw)
  for _, mapping in ipairs(mappings) do
    if exact(mapping, raw) then
      return mapping.desc ~= M.desc
    end
  end
  return false
end

-- Neovim lists file-local mappings newest first, and a nowait mapping wins only before every longer one.
local own = function(buffer)
  owned[buffer] = true
  local mappings = {}
  for _, spec in ipairs(specs) do
    mappings[spec.mode] = mappings[spec.mode] or vim.api.nvim_buf_get_keymap(buffer, spec.mode)
    local here = mappings[spec.mode]
    if not mine(first_for(here, spec.raw), spec.raw) and not someone_elses(here, spec.raw) then
      pcall(vim.api.nvim_buf_del_keymap, buffer, spec.mode, spec.key)
      vim.api.nvim_buf_set_keymap(buffer, spec.mode, spec.key, "", {
        nowait = true,
        desc = M.desc,
        callback = spec.callback,
      })
    end
  end
end

M.enable = function(keys, on_prefix)
  specs = vim.tbl_map(function(spec)
    return {
      mode = spec.mode,
      key = spec.key,
      raw = vim.keycode(spec.key),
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
  vim.api.nvim_create_autocmd("LspAttach", {
    group = group,
    callback = function(event)
      own(event.buf)
      vim.schedule(function()
        if group and vim.api.nvim_buf_is_valid(event.buf) then
          own(event.buf)
        end
      end)
    end,
  })
  vim.api.nvim_create_autocmd("SafeState", {
    group = group,
    callback = function()
      own(vim.api.nvim_get_current_buf())
    end,
  })
end

M.disable = function()
  if group then
    vim.api.nvim_del_augroup_by_id(group)
  end
  for buffer in pairs(owned) do
    for _, spec in ipairs(vim.api.nvim_buf_is_valid(buffer) and specs or {}) do
      if not someone_elses(vim.api.nvim_buf_get_keymap(buffer, spec.mode), spec.raw) then
        pcall(vim.api.nvim_buf_del_keymap, buffer, spec.mode, spec.key)
      end
    end
  end
  group, specs, owned = nil, {}, {}
end

return M
