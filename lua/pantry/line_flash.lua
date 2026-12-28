-- `vim.hl.range`, and for whole lines also over another plugin's line highlight. Neovim draws a line highlight that
-- sets a text color on top of every range, so only a line highlight of a higher priority shows there.
return function(buf, namespace, group, start, finish, opts)
  if opts.regtype ~= "V" then
    return vim.hl.range(buf, namespace, group, start, finish, opts)
  end
  local first = start[1]
  local last = math.min(finish[1], vim.api.nvim_buf_line_count(buf) - 1)
  local marks = {}
  local mark = function(row, look)
    look.priority, look.strict = opts.priority, false
    marks[#marks + 1] = vim.api.nvim_buf_set_extmark(buf, namespace, row, 0, look)
  end
  local others = vim.api.nvim_buf_get_extmarks(
    buf,
    -1,
    { first, 0 },
    { last, -1 },
    { details = true, overlap = true, type = "sign" }
  )
  mark(first, { hl_group = group, end_row = last + 1 })
  for _, other in ipairs(others) do
    local row, details = other[2], other[4]
    if details.line_hl_group then
      mark(math.max(row, first), {
        line_hl_group = group,
        end_row = math.min(math.max(details.end_row or row, row), last),
      })
    end
  end
  local clear = function()
    if vim.api.nvim_buf_is_valid(buf) then
      for _, id in ipairs(marks) do
        vim.api.nvim_buf_del_extmark(buf, namespace, id)
      end
    end
  end
  return vim.defer_fn(clear, opts.timeout), clear
end
