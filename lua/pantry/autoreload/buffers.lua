local M = {}

M.file_path = function(buf)
  local name = vim.api.nvim_buf_get_name(buf)
  if name ~= "" and vim.bo[buf].buftype == "" and not vim.b[buf].pantry_ansible_vault then
    return name
  end
end

M.attach = function(following)
  local group = vim.api.nvim_create_augroup("pantry.autoreload", {})
  vim.api.nvim_create_autocmd({ "BufReadPost", "BufNewFile", "BufWritePost", "BufFilePost" }, {
    group = group,
    callback = function(event)
      local has_baseline = event.event == "BufReadPost" or event.event == "BufWritePost"
      following.watch(event.buf, has_baseline)
    end,
  })
  vim.api.nvim_create_autocmd({ "BufDelete", "BufWipeout" }, {
    group = group,
    callback = function(event)
      following.unwatch(event.buf)
    end,
  })
  -- Neovim raises its error for a deleted file only when nothing handles this event.
  vim.api.nvim_create_autocmd("FileChangedShell", {
    group = group,
    callback = function(event)
      if vim.v.fcs_reason == "deleted" then
        following.gone(event.buf)
      elseif vim.v.fcs_choice == "" then
        vim.v.fcs_choice = "ask"
      end
    end,
  })
  for _, buf in ipairs(vim.api.nvim_list_bufs()) do
    following.watch(buf)
  end
end

M.detach = function()
  pcall(vim.api.nvim_del_augroup_by_name, "pantry.autoreload")
end

return M
