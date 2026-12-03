local M = {}

M.path = function(ctx)
  if ctx.path == "" then
    return nil
  end
  local prefix, reason = ctx.git({ "rev-parse", "--show-prefix" })
  if prefix then
    return prefix .. vim.fs.basename(ctx.real_path)
  end
  if reason then
    return nil, reason
  end
  return vim.fn.fnamemodify(ctx.path, ":.")
end

M.lines = function(ctx)
  if ctx.first_line == ctx.last_line then
    return tostring(ctx.first_line)
  end
  return ctx.first_line .. "-" .. ctx.last_line
end

return M
