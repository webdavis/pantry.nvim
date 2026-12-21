-- Inside a coroutine git runs without blocking: the coroutine yields until git exits.
local run = function(argv, opts)
  local co = coroutine.running()
  if not co then
    return vim.system(argv, opts):wait()
  end
  vim.system(argv, opts, function(done)
    vim.schedule(function()
      coroutine.resume(co, done)
    end)
  end)
  return coroutine.yield()
end

local git = function(path, ...)
  local done = run({ "git", ... }, { cwd = path, text = true })
  return done.code == 0 and done.stdout or nil, vim.split(vim.trim(done.stderr or ""), "\n")[1]
end

local tracked = function(path, version)
  if version == nil then
    return "origin/HEAD"
  end
  if type(version) == "string" and git(path, "rev-parse", "--verify", "--quiet", "origin/" .. version) then
    return "origin/" .. version
  end
end

local commits_of = function(path, version)
  local fetched, why = git(path, "fetch", "--quiet", "origin")
  if not fetched then
    return "could not fetch: " .. why
  end
  local ref = tracked(path, version)
  if ref == nil then
    return false
  end
  local log, failed = git(path, "log", "--format=%H%x1f%ct%x1f%s%x1f%b%x1e", "HEAD.." .. ref)
  if not log then
    return "could not read the new commits: " .. failed
  end
  local commits = {}
  for rev, date, subject, body in log:gmatch("(%x+)\31(%d+)\31([^\31]*)\31([^\30]*)\30") do
    commits[#commits + 1] = { rev = rev, date = tonumber(date), subject = subject, body = body }
  end
  return commits
end

return function(wanted, progress)
  local found, plugins = {}, vim.pack.get(wanted, { info = false })
  for i, plugin in ipairs(plugins) do
    found[plugin.spec.name] = commits_of(plugin.path, plugin.spec.version)
    if progress then
      progress(i, #plugins)
    end
  end
  return found
end
