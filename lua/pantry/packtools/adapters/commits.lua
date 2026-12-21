local git = function(path, ...)
  local done = vim.system({ "git", ... }, { cwd = path, text = true }):wait()
  return done.code == 0 and done.stdout or nil
end

-- shortcut: a version range or tag waits on nothing, as only a branch has new commits to wait for.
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
    local ref = git(path, "fetch", "--quiet", "origin") and tracked(path, plugin.spec.version)
    local log = ref and git(path, "log", "--format=%H %ct", "HEAD.." .. ref) or ""
    local commits = {}
    for rev, date in log:gmatch("(%x+) (%d+)") do
      commits[#commits + 1] = { rev = rev, date = tonumber(date) }
    end
    found[plugin.spec.name] = commits
  end
  return found
end
