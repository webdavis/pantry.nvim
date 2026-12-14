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

M.typing = function()
  local cmdtype = vim.fn.getcmdtype()
  return cmdtype == "/" or cmdtype == "?"
end

M.inserting = function()
  local mode = vim.api.nvim_get_mode().mode:sub(1, 1)
  return mode == "i" or mode == "R"
end

local block = 1000
local long = 100000

local read = function(buf, pattern, first, last, found)
  if first > last then
    return true
  end
  local ok, raw = pcall(vim.fn.matchbufline, buf, pattern, first, last)
  for _, match in ipairs(ok and raw or {}) do
    table.insert(found, { row = match.lnum - 1, col = match.byteidx, end_col = match.byteidx + #match.text })
  end
  return ok
end

local bytes = function(buf, first, last)
  return vim.api.nvim_buf_get_offset(buf, last) - vim.api.nvim_buf_get_offset(buf, first - 1)
end

local read_short_lines = function(buf, pattern, first, last, found)
  local from = first
  for line = first, last do
    if bytes(buf, line, line) > long then
      if not read(buf, pattern, from, line - 1, found) then
        return false
      end
      found.skipped, from = true, line + 1
    end
  end
  return read(buf, pattern, from, last, found)
end

M.find = function(buf, pattern, spent)
  local found, last = {}, vim.api.nvim_buf_line_count(buf)
  for first = 1, last, block do
    local stop = math.min(first + block - 1, last)
    local short = not spent or bytes(buf, first, stop) <= long
    if not (short and read or read_short_lines)(buf, pattern, first, stop, found) then
      return {}
    end
    if spent and first + block <= last and spent() then
      found.scanned = first + block - 1
      return found
    end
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
