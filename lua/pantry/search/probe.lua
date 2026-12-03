local M = {}

M.case = function()
  return vim.o.ignorecase, vim.o.smartcase
end

M.tick = vim.api.nvim_buf_get_changedtick

M.find = function(buf, pattern)
  local found = {}
  local ok, raw = pcall(vim.fn.matchbufline, buf, pattern, 1, "$")
  for _, match in ipairs(ok and raw or {}) do
    table.insert(found, { row = match.lnum - 1, col = match.byteidx, end_col = match.byteidx + #match.text })
  end
  return found
end

M.native_total = function(buf, pattern)
  if pattern == vim.fn.getreg("/") then
    local ok, count = pcall(vim.api.nvim_buf_call, buf, function()
      return vim.fn.searchcount({ maxcount = 0, timeout = 0 })
    end)
    return ok and count.total or nil
  end
end

return M
