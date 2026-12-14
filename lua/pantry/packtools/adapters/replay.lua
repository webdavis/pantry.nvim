local M = {}

local file_events = { "BufReadPre", "BufReadPost", "FileType" }

M.groups = function()
  local names, seen = {}, {}
  for _, autocmd in ipairs(vim.api.nvim_get_autocmds({})) do
    local name = autocmd.group_name
    if name and not seen[name] then
      seen[name] = true
      names[#names + 1] = name
    end
  end
  return names
end

M.buffers = function()
  return vim.tbl_filter(function(buffer)
    return vim.api.nvim_buf_is_loaded(buffer) and vim.api.nvim_buf_get_name(buffer) ~= ""
  end, vim.api.nvim_list_bufs())
end

M.replay = function(group, buffer)
  for _, event in ipairs(file_events) do
    vim.api.nvim_exec_autocmds(event, { group = group, buffer = buffer, modeline = false })
  end
end

return M
