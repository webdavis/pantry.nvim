local M = {}

local readable = { health = true, list = true, log = true, pending = true, times = true }

M.print = function(actions, name, write, plugin)
  if name == "restore" then
    local rows, ok = actions.bootstrap()
    write(vim.json.encode(rows, { sort_keys = true }))
    return ok
  end
  if name == "clean" or name == "build" or name == "undo" then
    local rows = name == "clean" and actions.clean() or name == "undo" and actions.undo(plugin) or actions.build_due()
    write(vim.json.encode(rows, { sort_keys = true }))
    return require("pantry.packtools.core.worked")(rows)
  end
  if not readable[name] then
    local known = "build, clean, health, list, log, pending, restore, times, undo"
    write(vim.json.encode({ error = ("%s is not one of %s"):format(name, known) }))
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
