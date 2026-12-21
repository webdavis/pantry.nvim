local M = {}

local readable = {
  config_check = true,
  health = true,
  list = true,
  log = true,
  pending = true,
  size = true,
  times = true,
  unused = true,
}

M.print = function(actions, name, write, plugin, dir)
  if name == "restore" then
    local rows, ok = actions.bootstrap()
    write(vim.json.encode(rows, { sort_keys = true }))
    return ok
  end
  local changing = {
    bisect_bad = actions.bisect_bad,
    bisect_good = actions.bisect_good,
    bisect_reset = actions.bisect_reset,
    bisect_start = actions.bisect_start,
    clean = actions.clean,
    build = actions.build_due,
    undo = function()
      return actions.undo(plugin)
    end,
    check = function()
      return actions.check({ plugin })
    end,
    use_local = function()
      return actions.use_local(plugin, dir)
    end,
    use_remote = function()
      return actions.use_remote(plugin)
    end,
    keep = function()
      return actions.keep(plugin)
    end,
    try_clean = function()
      return actions.try_clean(plugin)
    end,
  }
  if changing[name] then
    local rows = changing[name]()
    write(vim.json.encode(rows, { sort_keys = true }))
    return require("pantry.packtools.core.worked")(rows)
  end
  if not readable[name] then
    local known =
      "bisect_bad, bisect_good, bisect_reset, bisect_start, build, check, clean, config_check, health, keep, list, log, pending, restore, size, times, try_clean, undo, unused, use_local, use_remote"
    write(vim.json.encode({ error = ("%s is not one of %s"):format(name, known) }))
    return false
  end
  write(vim.json.encode(actions[name](plugin), { sort_keys = true }))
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
