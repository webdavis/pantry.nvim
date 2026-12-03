local t = require("test.testutil")

local M = {}

M.buffer = function(lines, name)
  local buf = vim.api.nvim_create_buf(name ~= nil, name == nil)
  t.finally(function()
    if vim.api.nvim_buf_is_valid(buf) then
      vim.api.nvim_buf_delete(buf, { force = true })
    end
  end)
  if name then
    vim.api.nvim_buf_set_name(buf, vim.fn.getcwd() .. "/" .. name)
  end
  vim.api.nvim_buf_set_lines(buf, 0, -1, false, lines)
  return buf
end

M.keep_search = function()
  local search, hlsearch = vim.fn.getreginfo("/"), vim.v.hlsearch
  t.finally(function()
    vim.fn.setreg("/", search)
    vim.v.hlsearch = hlsearch
  end)
end

return M
