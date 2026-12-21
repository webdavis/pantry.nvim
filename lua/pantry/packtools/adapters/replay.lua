local files = require("pantry.packtools.adapters.files")

local M = {}

local file_events = { "BufReadPre", "BufReadPost", "FileType" }

local settle_patterns = {
  "ftplugin/%s.{vim,lua}",
  "ftplugin/%s_*.{vim,lua}",
  "ftplugin/%s/*.{vim,lua}",
  "indent/%s.{vim,lua}",
  "after/ftplugin/%s.{vim,lua}",
  "after/ftplugin/%s_*.{vim,lua}",
  "after/ftplugin/%s/*.{vim,lua}",
  "after/indent/%s.{vim,lua}",
}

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

M.settle = function(entry, buffer)
  local filetype = vim.bo[buffer].filetype
  local root = filetype ~= "" and files.root(entry)
  if not root then
    return
  end
  vim.api.nvim_buf_call(buffer, function()
    for _, name in ipairs(vim.split(filetype, ".", { plain = true })) do
      for _, pattern in ipairs(settle_patterns) do
        for _, file in ipairs(vim.fn.globpath(root, pattern:format(name), false, true)) do
          vim.cmd.source(vim.fn.fnameescape(file))
        end
      end
    end
  end)
end

-- A buffer whose FileType event fires after the load has had Neovim source the plugin's file type plugins already,
-- when Neovim loads file type plugins at all.
M.settle_after = function(entry, buffer)
  local typed = false
  local id = vim.api.nvim_create_autocmd("FileType", {
    buffer = buffer,
    callback = function()
      typed = true
    end,
  })
  return function()
    vim.schedule(function()
      pcall(vim.api.nvim_del_autocmd, id)
      if vim.api.nvim_buf_is_valid(buffer) and not (typed and vim.g.did_load_ftplugin == 1) then
        M.settle(entry, buffer)
      end
    end)
  end
end

return M
