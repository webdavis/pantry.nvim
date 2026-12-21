local M = {}

local breaks = function(commit)
  return commit.subject:match("^%a+!:")
    or commit.subject:match("^%a+%b()!:")
    or ("\n" .. commit.body):find("\nBREAKING[ -]CHANGE:")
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

M.pending = function(ports)
  return function(wanted, progress)
    local rows = {}
    for name, commits in vim.spairs(ports.commits(wanted, progress)) do
      if type(commits) == "table" and #commits > 0 then
        local log = vim.tbl_map(function(commit)
          return { rev = commit.rev, subject = commit.subject }
        end, commits)
        rows[#rows + 1] = vim.tbl_extend("error", { plugin = name, commits = #commits, log = log }, M.of(commits))
      end
      if type(commits) == "string" then
        rows[#rows + 1] = { plugin = name, message = commits, failed = true }
      end
      if commits == false then
        rows[#rows + 1] = { plugin = name, message = "version ranges and tags show no new commits", info = true }
      end
    end
    return rows
  end
end

return M
