local M = {}

local readable = { health = true, list = true, log = true, times = true }

M.print = function(actions, name, write)
  if not readable[name] then
    write(vim.json.encode({ error = ("%s is not one of health, list, log, times"):format(name) }))
    return false
  end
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
