local M = {}

M.status = { "status", "--porcelain", "-z", "--branch", "--untracked-files=all" }
M.ignore = { "check-ignore", "--stdin", "-z" }
M.log = { "log", "-1", "--format=%ct%x00%s" }
M.unstaged = { "diff", "--numstat", "-z", "--no-relative" }
M.staged = { "diff", "--cached", "--numstat", "-z", "--no-relative" }

local HOOK_ENVIRONMENT = { "GIT_DIR", "GIT_WORK_TREE", "GIT_INDEX_FILE", "GIT_OBJECT_DIRECTORY", "GIT_COMMON_DIR" }

M.argv = function(root, question)
  local argv = { "env" }
  for _, name in ipairs(HOOK_ENVIRONMENT) do
    vim.list_extend(argv, { "-u", name })
  end
  return vim.list_extend(vim.list_extend(argv, { "git", "--no-optional-locks", "-C", root }), question)
end

M.commit = function(output)
  local time, subject = (output or ""):match("^(%d+)%z([^\n]*)")
  if time then
    return { time = tonumber(time), subject = subject }
  end
end

M.ignored = function(result)
  if result.code ~= 0 and result.code ~= 1 then
    return nil
  end
  local ignored = {}
  for path in result.stdout:gmatch("[^%z]+") do
    ignored[path] = true
  end
  return ignored
end

return M
