local M = {}

local written = function(record)
  return table.concat(record.keys):lower()
end

local recorded = function(record, sets)
  for index = #sets, 1, -1 do
    local set = sets[index]
    if set.mode == record.mode and set.keys:lower() == written(record) then
      local source, line = set.source:match("^(.*):(%d+)$")
      return source, tonumber(line)
    end
  end
end

local searched = function(record, file, leader)
  local wanted = { written(record) }
  if leader and wanted[1]:sub(1, #leader) == leader:lower() then
    wanted[2] = "<leader>" .. wanted[1]:sub(#leader + 1)
  end
  for number, text in ipairs(vim.fn.readfile(file)) do
    for _, keys in ipairs(wanted) do
      if text:lower():find(keys, 1, true) then
        return number
      end
    end
  end
end

M.to = function(record, sets, leader)
  if record.tag then
    return vim.cmd.help(record.tag)
  end
  local file, line = record.source, record.line
  if file and not line then
    local set_in, set_at = recorded(record, sets or {})
    file, line = set_in or file, set_at
  end
  if not (file and vim.uv.fs_stat(file)) then
    return
  end
  line = line or searched(record, file, leader)
  vim.cmd.edit(vim.fn.fnameescape(file))
  vim.api.nvim_win_set_cursor(0, { math.min(line or 1, vim.api.nvim_buf_line_count(0)), 0 })
end

return M
