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
  return done.code == 0 and done.stdout or nil
end

local tracked = function(path, version)
  if version == nil then
    return "origin/HEAD"
  end
  if type(version) == "string" and git(path, "rev-parse", "--verify", "--quiet", "origin/" .. version) then
    return "origin/" .. version
  end
end

return function(wanted)
  local found = {}
  for _, plugin in ipairs(vim.pack.get(wanted, { info = false })) do
    local path = plugin.path
    local fetched = git(path, "fetch", "--quiet", "origin")
    local ref = tracked(path, plugin.spec.version)
    local log = fetched and ref and git(path, "log", "--format=%H%x1f%ct%x1f%s%x1f%b%x1e", "HEAD.." .. ref) or ""
    local commits = {}
    for rev, date, subject, body in log:gmatch("(%x+)\31(%d+)\31([^\31]*)\31([^\30]*)\30") do
      commits[#commits + 1] = { rev = rev, date = tonumber(date), subject = subject, body = body }
    end
    found[plugin.spec.name] = ref ~= nil and commits
  end
  return found
end
