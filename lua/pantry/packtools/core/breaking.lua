local M = {}

local breaks = function(commit)
  return commit.subject:match("^%a+!:")
    or commit.subject:match("^%a+%b()!:")
    or ("\n" .. commit.body):find("\nBREAKING CHANGE:")
end

M.of = function(commits)
  local found = {}
  for _, commit in ipairs(commits) do
    if breaks(commit) then
      found[#found + 1] = { rev = commit.rev, subject = commit.subject }
    end
  end
  return #found > 0 and { breaking = true, breaking_commits = found } or {}
end

return M
