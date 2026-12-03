local M = {}

M.case = function()
  return vim.o.ignorecase, vim.o.smartcase
end

M.dialect = function()
  local last, history, magic, accepted

  local remember = function(pattern, current)
    local generation = vim.fn.histnr("search")
    if accepted ~= nil then
      current, accepted, last = accepted, nil, nil
    end
    if last ~= pattern or history ~= generation then
      last, history, magic = pattern, generation, current
    end
    return magic
  end

  local options = function(pattern, typing)
    local current = vim.o.magic
    if not typing then
      current = remember(pattern, current)
    end
    return current, vim.o.regexpengine, vim.o.cpoptions:find("l", 1, true) ~= nil
  end

  return {
    options = options,
    magic_changed = function()
      remember(vim.fn.getreg("/"), vim.v.option_old)
    end,
    accepted_search = function()
      if vim.fn.getcmdline() ~= "" then
        accepted = vim.o.magic
      end
    end,
  }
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
