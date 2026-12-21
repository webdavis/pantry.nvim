local M = {}

local OURS = "/%.pantry%-eval%-%d+%-%d+%.yml$"

M.new = function(deps)
  local leftovers = {}
  local open = {}

  local list = function(pid)
    return vim.fs.joinpath(deps.dir, tostring(pid))
  end

  local save = function()
    local paths = vim.tbl_keys(open)
    if #paths == 0 then
      os.remove(list(deps.pid()))
    else
      vim.fn.mkdir(deps.dir, "p")
      vim.fn.writefile(paths, list(deps.pid()))
    end
  end

  leftovers.write = function(path, lines)
    open[path] = true
    save()
    vim.fn.writefile(lines, path)
  end

  leftovers.remove = function(path)
    os.remove(path)
    open[path] = nil
    save()
  end

  leftovers.sweep = function()
    if vim.fn.isdirectory(deps.dir) == 0 then
      return
    end
    for name in vim.fs.dir(deps.dir) do
      local pid = tonumber(name)
      if pid and pid ~= deps.pid() and not deps.alive(pid) then
        local ok, paths = pcall(vim.fn.readfile, list(pid))
        for _, path in ipairs(ok and paths or {}) do
          if path:match(OURS) then
            os.remove(path)
          end
        end
        os.remove(list(pid))
      end
    end
  end

  return leftovers
end

return M.new({
  dir = vim.fs.joinpath(vim.fn.stdpath("state"), "pantry", "ansible-eval"),
  pid = vim.fn.getpid,
  alive = function(pid)
    return vim.uv.kill(pid, 0) == 0
  end,
})
