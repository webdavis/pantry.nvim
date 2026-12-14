local M = {}

local readable = { health = true, list = true, log = true, times = true }

M.print = function(actions, name, write)
  if name == "restore" then
    local rows, ok = actions.bootstrap()
    write(vim.json.encode(rows, { sort_keys = true }))
    return ok
  end
  if name == "clean" then
    local rows = actions.clean()
    write(vim.json.encode(rows, { sort_keys = true }))
    return require("pantry.packtools.core.worked")(rows)
  end
  if not readable[name] then
    write(vim.json.encode({ error = ("%s is not one of clean, health, list, log, restore, times"):format(name) }))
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
