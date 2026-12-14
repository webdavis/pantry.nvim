local M = {}

M.print = function(actions, name, write)
  write(vim.json.encode(actions[name](), { sort_keys = true }))
  return true
end

M.stdout = function(line)
  io.stdout:write(line, "\n")
end

M.exit = function(ok)
  if not ok then
    vim.cmd.cquit(1)
  end
end

return M
