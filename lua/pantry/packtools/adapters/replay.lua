local files = require("pantry.packtools.adapters.files")

local M = {}

local file_events = { "BufReadPre", "BufReadPost", "FileType" }

local settle_patterns =
  { "ftplugin/%s.{vim,lua}", "ftplugin/%s_*.{vim,lua}", "ftplugin/%s/*.{vim,lua}", "indent/%s.{vim,lua}" }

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

return M
