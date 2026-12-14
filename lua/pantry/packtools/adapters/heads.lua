return function(paths)
  local running = {}
  for _, path in ipairs(paths) do
    local ok, job = pcall(vim.system, { "git", "rev-parse", "HEAD" }, { cwd = path, text = true })
    running[path] = ok and job or nil
  end
  local heads = {}
  for path, job in pairs(running) do
    local done = job:wait()
    heads[path] = done.code == 0 and vim.trim(done.stdout) or nil
  end
  return heads
end
