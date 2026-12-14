return function(paths)
  local running = {}
  for _, path in ipairs(paths) do
    local argv = { "git", "--git-dir=" .. path .. "/.git", "rev-parse", "HEAD" }
    local ok, job = pcall(vim.system, argv, { cwd = path, text = true })
    running[path] = ok and job or nil
  end
  local heads = {}
  for path, job in pairs(running) do
    local done = job:wait()
    heads[path] = done.code == 0 and vim.trim(done.stdout) or nil
  end
  return heads
end
